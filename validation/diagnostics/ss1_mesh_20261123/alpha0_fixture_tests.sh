#!/bin/bash
# Round 9 P0.2: frozen-fixture tests of junction_seal_alpha0 = DIRECT vs ASYMPTOTIC.
# For each failure fixture (round 8, RES/r8/p02/<case>): g(z) scan of the picked pairs,
# Newton probe of the rejected step, face along U_old -> U_trial, and the face flux of
# U_old and U_trial with both options (continuity where DIRECT succeeds).
set -u
W=$(cd "$(dirname "$0")/../../.." && pwd)
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
BIN=${BIN:-$RES/bin/prims_f_r9}
D=$W/validation/diagnostics/ss1_mesh_20261123
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
for c in "P250_N51 51" "P250_N201 201" "P250_N101_dt0.25 101"; do
  set -- $c; NAME=$1; N=$2; F=$RES/r8/p02/$NAME; O=$RES/r9/p02/$NAME; mkdir -p $O
  DT=$(awk 'NR==2{print $2}' $RES/runs/$NAME/last_rejected_state.dat)
  for mode in DIRECT ASYMPTOTIC; do
    python3 $D/make_deck.py $F/probe.nml $O/probe_$mode.nml "out_dir='$O/out_$mode'" "junction_seal_alpha0='$mode'"
    PRIMS_GSCAN_IN=$F/pairs.txt PRIMS_GSCAN_OUT=$O/gscan_$mode.csv $BIN $O/probe_$mode.nml > $O/gscan_$mode.stdout 2>&1
    PRIMS_NEWTON_PROBE_OUT=$O/newton_$mode.csv PRIMS_NEWTON_PROBE_OLD=$F/U_old.txt PRIMS_NEWTON_PROBE_DT=$DT \
      $BIN $O/probe_$mode.nml > $O/newton_$mode.stdout 2>&1
    python3 $D/make_deck.py $O/probe_$mode.nml $O/scan_$mode.nml "initial_u_file='$F/U_old.txt'"
    PRIMS_FACE_SCAN_OUT=$O/segment_$mode.csv PRIMS_FACE_SEGMENT_U=$F/U_trial.txt $BIN $O/scan_$mode.nml > $O/segment_$mode.stdout 2>&1
  done
  python3 - $O <<'EOF'
import csv, math, sys
o = sys.argv[1]
def rows(f): return list(csv.DictReader(open(o + '/' + f)))
print('==', o.split('/')[-1])
for mode in ('DIRECT', 'ASYMPTOTIC'):
    g = rows('gscan_%s.csv' % mode)
    z0 = [r for r in g if float(r['z']) == 0.0]
    nz0 = sum(int(r['inner_status']) != 0 for r in z0)
    small = [r for r in g if 0 < float(r['z']) <= 0.05 and int(r['inner_status']) != 0]
    faces = sorted(set((r['pair'], r['status']) for r in g))
    n = rows('newton_%s.csv' % mode)
    it = [(r['iteration'], r['status'], r['scaled_norm'].strip()[:10], r['config'].strip()[:3]) for r in n if r['kind'] == 'ITER']
    ls = sorted(set(r['status'] for r in n if r['kind'] == 'LINE'))
    s = [r for r in rows('segment_%s.csv' % mode) if r['kind'] == 'SEGMENT']
    st = sorted(set(r['status'] for r in s)); cf = sorted(set(r['config'].strip()[:3] for r in s))
    f3 = [float(r['FP3']) for r in s if r['status'] == '0']
    jumps = max((abs(b - a) for a, b in zip(f3, f3[1:])), default=float('nan'))
    print(' %-10s z=0 inner failures %d/%d; inner failures in (0,0.05]: %d; face status per pair %s' % (mode, nz0, len(z0), len(small), faces))
    print('            Newton iterates %s; line-search statuses %s' % (it[:5], ls))
    print('            segment: statuses %s configs %s, max |dF3| between neighbours %.3e (n=%d)' % (st, cf, jumps, len(s)))
# continuity ON vs OFF on the face scan of U_old (all faces) where DIRECT succeeds
a = {(r['kind'], r['face_left_cell'], r['theta']): r for r in rows('segment_DIRECT.csv')}
b = {(r['kind'], r['face_left_cell'], r['theta']): r for r in rows('segment_ASYMPTOTIC.csv')}
dmax, n = 0.0, 0
for k, ra in a.items():
    rb = b.get(k)
    if rb and ra['status'] == '0' and rb['status'] == '0':
        for c in ('FP1', 'FP2', 'FP3'):
            x, y = float(ra[c]), float(rb[c])
            dmax = max(dmax, abs(x - y) / max(abs(x), 1e-300)); n += 1
print('   continuity DIRECT vs ASYMPTOTIC where both succeed: max rel |dF| = %.3e over %d values' % (dmax, n))
EOF
done
