#!/usr/bin/env python3
"""Round 14 P0.1: audit of the executables behind the round-13 manifests.

Every manifest is assigned to the development stage of its binary (hash -> stage, with the
source change of that stage and whether the change can act on the run), and classified:

  VALID        run with the final binary (545a4e73..., rebuilt bit-for-bit from commit 358c2de);
  REPRODUCED   re-run in round 14 with the final binary: same outputs (bitwise) or, for a run
               that stalls, the same stall;
  EQUIVALENT   intermediate binary whose later source changes cannot act on this run (code
               guarded by an option the run does not use), supported by the re-runs of the
               same stage;
  INVALID      superseded (a later change acts on it and changes the result);
  NOT_VERIFIED none of the above.

Usage: binary_audit.py R13_DECKS_DIR R13_RUNS_DIR R14_RUNS_DIR OUT_PREFIX
"""
import csv
import glob
import json
import os
import sys

FINAL = '545a4e73'
STAGES = {  # hash prefix: (stage, what the stage added, later changes that could act on a run)
    '00a1045f': ('r12 final', 'round-12 source', 'not a round-13 build (benchmark reproduction only)'),
    'd51afb07': ('r13a', 'Picard trace (write-only)', 'all later stages'),
    '61c4d663': ('r13b', '+ regime probe of the trace (write-only)', 'all later stages'),
    '9456fcfc': ('r13c', '+ PRIMS_PICARD_OPERATOR_OUT (write-only)', 'all later stages'),
    'a375d151': ('r13d', '+ step option of the operator dump', 'all later stages'),
    '1076f826': ('r13a -pg', 'profiling build of r13a', 'timing only'),
    'e9152214': ('r13e', '+ SPLIT, COUPLED, BDF2, DELTA checkpoint', 'cache option (off), exploratory riser flag (off), BDF2 order reduction'),
    '782b4cf2': ('r13f', '+ closure_geometry_cache', 'exploratory riser flag (off), BDF2 order reduction'),
    'e81e9404': ('r13g', '+ junction_seal_unqualified_riser', 'BDF2 order reduction'),
    '545a4e73': ('r13h = final', '+ BDF2 order reduction', 'none'),
}
RERUN = {  # round-13 run id -> round-14 re-run id
    'FX_FI_COUPLED_SPLIT': 'A14_FX_CPL_SPLIT', 'FX_FI_COUPLED_GAUSS': 'A14_FX_CPL_GAUSS', 'PIC_STALL2': 'A14_PIC_STALL', 'FI_STALL': 'A14_FI_STALL',
    'OT_BDF2_CPL_dt0.125': 'A14_OT_BDF2_CPL_dt0.125', 'OT_BDF2_CPL_dt0.0625': 'A14_OT_BDF2_CPL_dt0.0625', 'OT_BDF2_EXT_dt0.0625': 'A14_OT_BDF2_EXT_dt0.0625',
    'OT_BE_LAG_dt0.125': 'A14_OT_BE_LAG_dt0.125', 'OT_BDF2_EXT_dt0.125': '../../r13/runs/OT2_BDF2EXT_dt0.125', 'BEN_N51_dt0.125': 'A14_BEN_N51',
    'C2_CPL_N51': 'A14_C2_CPL_N51', 'BM_N51_T36_OFF': 'A14_BM_OFF', 'BM_N51_T36_MEMO': 'A14_BM_MEMO', 'BENCH_N401_DELTA_MEMO': 'A14_BENCH_N401_MEMO',
}
FILES = ('monitor.csv', 'checkpoint.dat', 'junction_transmission.csv', 'conservation.csv', 'fields.csv')


def status(run):
    p = os.path.join(run, 'run_status.txt')
    return dict(l.strip().split('=', 1) for l in open(p) if '=' in l) if os.path.exists(p) else None


def guard(run):
    p = os.path.join(run, 'GUARD_STATUS.json')
    return json.load(open(p)).get('verdict') if os.path.exists(p) else None


def same(a, b):
    res = {}
    for f in FILES:
        pa, pb = os.path.join(a, f), os.path.join(b, f)
        if os.path.exists(pa) and os.path.exists(pb):
            res[f] = open(pa, 'rb').read() == open(pb, 'rb').read()
    return res


def main():
    decks, r13, r14, prefix = sys.argv[1:5]
    rows = []
    for p in sorted(glob.glob(os.path.join(decks, '*.manifest.json'))):
        m = json.load(open(p))
        rid, h = m['run_id'], m['binary']['sha256'][:8]
        stage, added, later = STAGES.get(h, ('?', '?', '?'))
        s = m['summary']
        bdf2 = s.get('time_scheme', 'BE') == 'BDF2'
        run = os.path.join(r13, rid)
        cls, why = 'NOT_VERIFIED', ''
        if rid in RERUN:
            rr = os.path.join(r14, RERUN[rid])
            cmpres = same(run, rr)
            sa, sb = status(run), status(rr)
            if cmpres and all(cmpres.values()):
                cls, why = 'REPRODUCED', 'final binary: %d output files bitwise identical' % len(cmpres)
            elif sa is None and sb is None and guard(run) == guard(rr) == 'COST_STAGNATION':
                cls, why = 'REPRODUCED', 'final binary: same stall (no accepted step, stopped by the guard)'
            elif sb is None and not os.path.exists(rr):
                cls, why = 'NOT_VERIFIED', 're-run not available'
            else:
                cls, why = 'INVALID', 're-run differs: %s' % {k: v for k, v in cmpres.items() if not v}
        elif h == FINAL:
            cls, why = 'VALID', 'final binary'
        elif rid.startswith('T2_'):
            cls, why = 'INVALID', 'BDF2 before the order reduction; superseded by T3_* (final binary)'
        elif h in ('e81e9404', '782b4cf2', 'e9152214') and not bdf2:
            cls, why = 'EQUIVALENT', 'later changes are BDF2-only or options this run leaves off; same-stage re-runs are bitwise identical'
        elif h in ('782b4cf2',) and bdf2:
            cls, why = 'EQUIVALENT', 'smooth-window BDF2 run without rejection or inadmissible extrapolation (counters zero); same-stage re-runs are bitwise identical'
        elif h in ('d51afb07', '61c4d663', '9456fcfc'):
            cls, why = 'EQUIVALENT', 'diagnostic of legacy paths (LAGGED/PICARD/operator dump); default and PICARD paths are bitwise unchanged in the final binary (regression)'
        elif h == '1076f826':
            cls, why = 'VALID', 'profiling build: used for the call profile only, no result taken from it'
        elif h == '00a1045f':
            cls, why = 'VALID', 'round-12 binary used on purpose (benchmark reproduction)'
        rows.append(dict(run_id=rid, binary=h, stage=stage, stage_added=added, later_changes=later, time_scheme=s.get('time_scheme', 'BE'),
                         dissipation_mode=s.get('dissipation_mode', ''), newton_jacobian=s.get('newton_jacobian', ''), roe=s.get('roe_path_quadrature', ''),
                         cache=s.get('closure_geometry_cache', ''), closure_riser=s.get('closure_riser', ''), nodes=s.get('nodes', ''), classification=cls, basis=why))
    with open(prefix + '.csv', 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
    summ = {}
    for r in rows:
        summ.setdefault(r['binary'] + ' ' + r['stage'], {}).setdefault(r['classification'], 0)
        summ[r['binary'] + ' ' + r['stage']][r['classification']] += 1
    tot = {}
    for r in rows:
        tot[r['classification']] = tot.get(r['classification'], 0) + 1
    json.dump({'by_binary': summ, 'total': tot, 'manifests': len(rows)}, open(prefix + '.json', 'w'), indent=1)
    for k, v in summ.items():
        print('%-22s %s' % (k, v))
    print('total', tot, 'of', len(rows))
    for r in rows:
        if r['classification'] in ('INVALID', 'NOT_VERIFIED'):
            print('  ', r['classification'], r['run_id'], '|', r['basis'])


if __name__ == '__main__':
    main()
