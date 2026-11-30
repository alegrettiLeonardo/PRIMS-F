#!/usr/bin/env python3
"""Round 11 P0.1: audit of every re-derived deck (two or more '! derived from' lines).

For each deck: the overrides requested by its newest provenance line, the value the SOLVER
reads (binary with PRIMS_PARSE_ONLY_OUT, so nothing is run), and the keys whose requested
value was lost. Keys compared beyond the overrides: mesh, time step, IC, BC-relevant and
numerical/constitutive options. Output: CSV + JSON.

Usage: deck_audit.py [--all] BIN OUT_PREFIX ROOT [ROOT ...]

--all (round 12): audit every derived deck (one provenance line is enough) and report a
requested key that the solver does not echo as lost ('key?').
"""
import csv
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile

KEYS = ['out_dir', 'initial_u_file', 'time_dim', 'nodes', 'n_riser', 'dt_max_s', 'dt_start_s', 'tol_res',
        'junction_transmission', 'junction_seal', 'junction_seal_jacobian', 'junction_seal_alpha0',
        'junction_seal_alpha0_threshold', 'chexal_derivative', 'junction_t1_acoustic_curve',
        'dissipation_mode', 'closure_riser', 'closure_pipe', 'jac_dissipation_fd', 'newton_jacobian',
        'u1_storage', 'junction_seal_ijac_u2', 'junction_t1_acoustic_substeps']


def norm(v):
    v = v.strip().strip(',').strip()
    if v[:1] in "'\"":
        return v.strip("'\"").rstrip()
    if v.upper() in ('.TRUE.', 'T', '.T.'):
        return 'T'
    if v.upper() in ('.FALSE.', 'F', '.F.'):
        return 'F'
    try:
        return repr(float(v.replace('d', 'e').replace('D', 'e')))
    except ValueError:
        return v.upper()


def eff_namelist(binary, deck):
    with tempfile.TemporaryDirectory() as d:
        out = os.path.join(d, 'eff.nml')
        subprocess.run([binary, deck], env=dict(os.environ, PRIMS_PARSE_ONLY_OUT=out), cwd=d,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if not os.path.exists(out):
            return None
        e = {}
        for line in open(out):
            m = re.match(r'\s*([A-Za-z0-9_]+)=(.*?)\s*,?\s*$', line)
            if m:
                e[m.group(1).lower()] = m.group(2)
        return e


def sha(p):
    return hashlib.sha256(open(p, 'rb').read()).hexdigest()


def main():
    args = sys.argv[1:]
    every = '--all' in args
    binary, prefix, *roots = [x for x in args if x != '--all']
    rows = []
    for root in roots:
        for dp, dn, fn in os.walk(root):
            for f in sorted(fn):
                if not f.endswith('.nml'):
                    continue
                p = os.path.join(dp, f)
                L = open(p, errors='replace').read().split('\n')
                hdr = [l for l in L if l.startswith('! derived from')]
                if len(hdr) < (1 if every else 2):
                    continue
                req = dict(re.findall(r"(\w+)=('[^']*'|\S+)", hdr[0].split(' with: ', 1)[1]))
                eff = eff_namelist(binary, p)
                lost = []
                if eff is None:
                    lost = ['PARSE_FAILED']
                else:
                    for k, v in req.items():
                        if k.lower() in eff and norm(eff[k.lower()]) != norm(v):
                            lost.append(k)
                        elif every and k.lower() not in eff:
                            lost.append(k + '?')
                rows.append(dict(deck=p, sha256=sha(p), parent=hdr[min(1, len(hdr) - 1)].split(' with: ')[0].replace('! derived from ', ''),
                                 requested=req, lost=lost,
                                 effective={k: (norm(eff[k]) if eff and k in eff else None) for k in KEYS}))
    with open(prefix + '.json', 'w') as f:
        json.dump(rows, f, indent=1)
    with open(prefix + '.csv', 'w', newline='') as f:
        w = csv.writer(f)
        w.writerow(['deck', 'sha256', 'lost_keys'] + ['eff_' + k for k in KEYS])
        for r in rows:
            w.writerow([r['deck'], r['sha256'][:12], ' '.join(r['lost'])] + [r['effective'][k] for k in KEYS])
    print('derived decks:' if every else 're-derived decks:', len(rows), '; with lost overrides:', sum(1 for r in rows if r['lost']))


if __name__ == '__main__':
    main()
