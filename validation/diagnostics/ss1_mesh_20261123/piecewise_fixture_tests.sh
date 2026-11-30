#!/bin/bash
# Round 10 P0.5: H4 Fanning-switch fixture (P250_N51, 53.98 s) with the T1 acoustic curve
# LINEAR (current) vs PIECEWISE: F3* over the 81-state family (A->B segment + perturbations),
# continuity of the face flux, and the Newton probe of the rejected step.
set -u
W=$(cd "$(dirname "$0")/../../.." && pwd)
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
BIN=${BIN:-$RES/bin/prims_f_r10b}
D=$W/validation/diagnostics/ss1_mesh_20261123
F=$RES/r8/p02/P250_N51; P=$RES/r9/p03; O=$RES/r10/p05; mkdir -p $O
DT=$(awk 'NR==2{print $2}' $RES/runs/P250_N51/last_rejected_state.dat)
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
for mode in LINEAR PIECEWISE; do
  python3 $D/make_deck.py $F/probe.nml $O/probe_$mode.nml "out_dir='$O/out_$mode'" "junction_t1_acoustic_curve='$mode'"
  PRIMS_GSCAN_Z0=0.4838 PRIMS_GSCAN_Z1=0.4839 PRIMS_GSCAN_IN=$P/pairs_family.txt PRIMS_GSCAN_OUT=$O/family_$mode.csv $BIN $O/probe_$mode.nml > /dev/null 2>&1
  PRIMS_NEWTON_PROBE_OUT=$O/newton_$mode.csv PRIMS_NEWTON_PROBE_OLD=$F/U_old.txt PRIMS_NEWTON_PROBE_DT=$DT $BIN $O/probe_$mode.nml > /dev/null 2>&1
done
python3 - $O $P/pairs_family.txt.meta <<'EOF'
import csv, sys
o = sys.argv[1]; meta = [l.strip() for l in open(sys.argv[2])]
for mode in ('LINEAR', 'PIECEWISE'):
    rows = [r for r in csv.DictReader(open(o + '/family_%s.csv' % mode)) if r['z'] == csv.DictReader(open(o + '/family_%s.csv' % mode)).__next__()['z']]
    f3 = [float(r['F3']) for r in rows]; st = [r['status'] for r in rows]
    seg = f3[:41]
    jumps = [abs(b - a) for a, b in zip(seg, seg[1:])]
    pert = f3[41:]
    print('%-10s statuses %s | segment A->B: F3* %.10f .. %.10f, max neighbour jump %.3e (40 steps), sum |dF3| %.3e | perturbed A: spread %.3e' % (
        mode, sorted(set(st)), seg[0], seg[-1], max(jumps), sum(jumps), max(pert) - min(pert)))
    n = list(csv.DictReader(open(o + '/newton_%s.csv' % mode)))
    print('           Newton iterates', [(r['status'], r['scaled_norm'].strip()[:9], r['F3'].strip()[:16]) for r in n if r['kind'] == 'ITER'][:6])
EOF
