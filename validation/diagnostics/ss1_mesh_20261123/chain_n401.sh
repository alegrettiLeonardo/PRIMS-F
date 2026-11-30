#!/bin/bash
# P0.3 mesh chain for N401: discrete steady state (backward Euler, dt 1e4 s, no
# perturbation; starting guess interpolated from the N201 steady state, see
# prolong_u.py) -> 0.01 s run from its checkpoint (consistent field snapshot) ->
# DeltaP = 250 Pa / w = 2 m IC (make_perturbed_ic.py) -> transient to 130 s.
# Usage: chain_n401.sh [WAIT_PATTERN]  (waits until no process matches the pattern)
set -u
W=$(cd "$(dirname "$0")/../../.." && pwd)
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
D=$W/validation/diagnostics/ss1_mesh_20261123
N=${N:-401}
if [ $# -ge 1 ]; then while pgrep -f "$1" > /dev/null; do sleep 60; done; fi
python3 $D/prolong_u.py $RES/ic/U_N201_dp0.txt 201 $N $RES/ic/U_N${N}_guess_from_N201.txt
$D/run_case.sh SS_N$N 21600 nodes=$N n_riser=$N initial_u_file="'$RES/ic/U_N${N}_guess_from_N201.txt'" \
  dt_start_s=1.0e4 dt_max_s=1.0e4 time_dim=4.0e3 output_interval_s=250.0 field_interval_s=1.0e5
python3 $D/ckpt_to_u.py $RES/runs/SS_N$N/checkpoint.dat $RES/ic/U_N${N}_ss_ckpt.txt
$D/run_case.sh SSX_N$N 3600 nodes=$N n_riser=$N initial_u_file="'$RES/ic/U_N${N}_ss_ckpt.txt'" time_dim=0.01 field_interval_s=1.0
cd $RES/ic
python3 $W/validation/diagnostics/p0p1c_20261119/make_perturbed_ic.py $RES/runs/SSX_N$N 250.0 2.0 343.0 U_N${N}_dp250.txt U_N${N}_dp250.json
python3 $W/validation/diagnostics/p0p1c_20261119/make_perturbed_ic.py $RES/runs/SSX_N$N 0.0 2.0 343.0 U_N${N}_dp0.txt U_N${N}_dp0.json
$D/run_case.sh P250_N$N 43200 nodes=$N n_riser=$N initial_u_file="'$RES/ic/U_N${N}_dp250.txt'" time_dim=130.0
