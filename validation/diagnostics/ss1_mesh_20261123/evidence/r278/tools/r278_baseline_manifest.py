#!/usr/bin/env python3
"""R27.8 P0.2: reproducible manifest of the frozen baselines (sha256 of binary, deck and key result files).

usage: r278_baseline_manifest.py RESULTS_ROOT OUT.csv
Baselines:
  R276_FIXED_STRATIFIED     legacy path (closure FIXED): R27.7 legacy-regression runs QR_c_* (8/8 bitwise vs R27.6) and
                            the R27.7 control runs C5_* (option set Z);
  R277_DYNAMIC_BURR_SUBCELL DYNAMIC_BURR + SUBCELL without a trace rule: fixtures F_D111_*;
  R277_BURR_TD_TRACE        DYNAMIC_BURR + SUBCELL + junction_trace_regime='BURR_TD': V5_*, V5X_*, JC_*.
The binary of each run is read from its MANIFEST.json (field bin or binary) when present.
"""
import csv, glob, hashlib, json, os, sys

SETS = {'R276_FIXED_STRATIFIED': ['QR_c_*', 'C5_*'],
        'R277_DYNAMIC_BURR_SUBCELL': ['F_D111_*'],
        'R277_BURR_TD_TRACE': ['V5_*', 'V5X_*', 'JC_*']}
FILES = ['monitor.csv', 'conservation.csv', 'run_status.txt', 'restart.dat', 'regime.csv', 'junction_trace_regime.csv']


def sha(p):
    if not os.path.isfile(p):
        return ''
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()


def status(run):
    d = {}
    p = f'{run}/run_status.txt'
    if os.path.isfile(p):
        for l in open(p):
            if '=' in l:
                k, v = l.split('=', 1); d[k.strip()] = v.strip()
    return d


def main(root, out):
    rows = []
    for name, pats in SETS.items():
        for pat in pats:
            for run in sorted(glob.glob(f'{root}/r277/runs/{pat}')):
                if not os.path.isdir(run):
                    continue
                rid = os.path.basename(run)
                deck = f'{root}/r277/decks/{rid}.nml'
                man = {}
                if os.path.isfile(f'{run}/MANIFEST.json'):
                    try:
                        man = json.load(open(f'{run}/MANIFEST.json'))
                    except Exception:
                        man = {}
                b = man.get('bin') or man.get('binary') or ''
                if isinstance(b, dict):
                    b = b.get('path', '')
                st = status(run)
                row = dict(BASELINE=name, RUN=rid, STATUS=st.get('status', ''), TERMINATION=st.get('termination_reason', ''),
                           REACHED_TIME_S=st.get('reached_time_s', ''), BINARY=os.path.basename(b), BINARY_SHA256=sha(b),
                           DECK_SHA256=sha(deck))
                for f in FILES:
                    row[f.upper().replace('.', '_') + '_SHA256'] = sha(f'{run}/{f}')
                rows.append(row)
    with open(out, 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()), lineterminator='\n')
        w.writeheader(); w.writerows(rows)
    for name in SETS:
        print(name, sum(1 for r in rows if r['BASELINE'] == name), 'runs')


if __name__ == '__main__':
    main(*sys.argv[1:3])
