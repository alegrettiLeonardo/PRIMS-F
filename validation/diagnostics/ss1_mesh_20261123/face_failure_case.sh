#!/bin/bash
# Reproduce a face failure on frozen states: scan all faces of Uold and Utrial (from
# last_rejected_state.dat) and the junction face along Uold -> Utrial.
# Usage: face_failure_case.sh RUN_NAME N
set -u
NAME=$1; N=$2
W=$(cd "$(dirname "$0")/../../.." && pwd)
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
BIN=${BIN:-$RES/bin/prims_f_r8}
D=$W/validation/diagnostics/ss1_mesh_20261123
O=$RES/r8/p02/$NAME; mkdir -p $O; cd $O
python3 $D/rejected_to_u.py $RES/runs/$NAME/last_rejected_state.dat U_old.txt U_trial.txt
BASE=$W/validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/T95_dt0.125_j2/T95_dt0.125_j2.nml
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
for which in old trial; do
  python3 $D/make_deck.py $BASE $O/scan_$which.nml "regime='scan_$which'" "out_dir='$O/out_$which'" \
    nodes=$N n_riser=$N initial_u_file="'$O/U_$which.txt'" time_dim=1.0
done
PRIMS_FACE_SCAN_OUT=$O/scan_old.csv PRIMS_FACE_SEGMENT_U=$O/U_trial.txt $BIN $O/scan_old.nml > $O/scan_old.stdout 2>&1
PRIMS_FACE_SCAN_OUT=$O/scan_trial.csv $BIN $O/scan_trial.nml > $O/scan_trial.stdout 2>&1
python3 - $O <<'EOF'
import csv, sys
o = sys.argv[1]
for f in ('scan_old.csv', 'scan_trial.csv'):
    rows = list(csv.DictReader(open(o + '/' + f)))
    bad = [r for r in rows if r['kind'] == 'FACE' and int(r['status']) != 0]
    print(f, 'faces with status != 0:', [(r['face_left_cell'], r['status']) for r in bad][:10])
    jn = [r for r in rows if r['kind'] == 'FACE' and r['config'] not in ('NaN', ' NaN') and 'NaN' not in r['config']]
    for r in jn[:3]:
        print('   junction face', r['face_left_cell'], 'status', r['status'], 'F*', r['FP1'], r['FP2'], r['FP3'], 'config', r['config'], 'g0', r['g0'])
rows = [r for r in csv.DictReader(open(o + '/scan_old.csv')) if r['kind'] == 'SEGMENT']
if rows:
    import math
    st = [int(r['status']) for r in rows]
    f3 = [float(r['FP3']) for r in rows]
    print('segment points', len(rows), 'statuses', sorted(set(st)))
    jumps = [(i, f3[i] - f3[i - 1]) for i in range(1, len(f3)) if all(map(math.isfinite, (f3[i], f3[i - 1])))]
    big = sorted(jumps, key=lambda x: -abs(x[1]))[:5]
    for i, dj in big:
        print('   largest dF3 step at theta=%s: %.3e (config %s -> %s, g0 %s -> %s, status %s -> %s)' % (
            rows[i]['theta'], dj, rows[i - 1]['config'], rows[i]['config'], rows[i - 1]['g0'], rows[i]['g0'], st[i - 1], st[i]))
    first_bad = next((r for r in rows if int(r['status']) != 0), None)
    if first_bad:
        print('   first failing theta', first_bad['theta'], 'status', first_bad['status'])
EOF
