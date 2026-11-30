#!/bin/bash
# Newton probe of a rejected step (PRIMS_NEWTON_PROBE_*): iterate from Utrial with Uold and the
# rejected dt (header of last_rejected_state.dat), recording the junction face per iterate and
# along x + lambda dx. Usage: newton_probe_case.sh RUN_NAME N
set -u
NAME=$1; N=$2
W=$(cd "$(dirname "$0")/../../.." && pwd)
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
BIN=${BIN:-$RES/bin/prims_f_r8}
D=$W/validation/diagnostics/ss1_mesh_20261123
O=$RES/r8/p02/$NAME; mkdir -p $O; cd $O
python3 $D/rejected_to_u.py $RES/runs/$NAME/last_rejected_state.dat U_old.txt U_trial.txt > /dev/null
DT=$(awk 'NR==2{print $2}' $RES/runs/$NAME/last_rejected_state.dat)
BASE=$W/validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/T95_dt0.125_j2/T95_dt0.125_j2.nml
python3 $D/make_deck.py $BASE $O/probe.nml "regime='probe'" "out_dir='$O/out_probe'" nodes=$N n_riser=$N \
  initial_u_file="'$O/U_trial.txt'" time_dim=1.0
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
PRIMS_NEWTON_PROBE_OUT=$O/newton_probe.csv PRIMS_NEWTON_PROBE_OLD=$O/U_old.txt PRIMS_NEWTON_PROBE_DT=$DT \
  $BIN $O/probe.nml > $O/probe.stdout 2>&1
echo "dt_nd=$DT"; grep -E 'NEWTON_PROBE|ERROR' $O/probe.stdout
python3 - $O/newton_probe.csv <<'EOF'
import csv, sys
rows = list(csv.DictReader(open(sys.argv[1])))
for r in rows:
    if r['kind'] == 'ITER':
        print('ITER %s status %s norm %s  F3* %s config %s g0 %s' % (r['iteration'], r['status'], r['scaled_norm'].strip(), r['F3'].strip(), r['config'].strip(), r['g0'].strip()))
        line = [x for x in rows if x['kind'] == 'LINE' and x['iteration'] == r['iteration']]
        st = sorted(set(x['status'] for x in line)); cf = sorted(set(x['config'].strip() for x in line))
        f3 = [float(x['F3']) for x in line if x['status'] == '0']
        print('    line search: statuses', st, 'configs', cf, 'F3 range %.6e' % ((max(f3) - min(f3)) if f3 else float('nan')))
EOF
