#!/bin/bash
# Discrete steady state by direct Newton on L(U) = 0 (PRIMS_STEADY_NEWTON_OUT), from the
# legacy sampled-ODE IC without perturbation, then the analytic linearization around it.
# Usage: steady_case.sh N   -> RES/steady/SN_N<N>.u (+ .log), RES/steady/LINA_N<N>.bin
set -u
N=$1
W=$(cd "$(dirname "$0")/../../.." && pwd)
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
BIN=${BIN:-$RES/bin/prims_f_r8}
BASE=$W/validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/T95_dt0.125_j2/T95_dt0.125_j2.nml
O=$RES/steady; mkdir -p $O; cd $O
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
python3 $W/validation/diagnostics/ss1_mesh_20261123/make_deck.py $BASE $O/SN_N$N.nml "regime='SN_N$N'" \
  "out_dir='$O/SN_N$N'" nodes=$N n_riser=$N perturbation_amplitude=0.0 time_dim=1.0
( time PRIMS_STEADY_NEWTON_OUT=$O/SN_N$N.u $BIN $O/SN_N$N.nml ) > $O/SN_N$N.stdout 2>&1
grep -E 'STEADY|real' $O/SN_N$N.stdout | tail -12
python3 $W/validation/diagnostics/ss1_mesh_20261123/make_deck.py $BASE $O/LINA_N$N.nml "regime='LINA_N$N'" \
  "out_dir='$O/LINA_N$N'" nodes=$N n_riser=$N initial_u_file="'$O/SN_N$N.u'" time_dim=1.0
( time PRIMS_LINEARIZATION_KIND=ANALYTIC PRIMS_LINEARIZATION_OUT=$O/LINA_N$N.bin $BIN $O/LINA_N$N.nml ) > $O/LINA_N$N.stdout 2>&1
grep -E 'LINEARIZATION|real' $O/LINA_N$N.stdout
