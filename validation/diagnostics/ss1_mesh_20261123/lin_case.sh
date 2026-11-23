#!/bin/bash
# usage: lin.sh N
N=$1
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
BASE=$W/validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/T95_dt0.125_j2/T95_dt0.125_j2.nml
mkdir -p $RES/lin $RES/decks
python3 $W/validation/diagnostics/ss1_mesh_20261123/make_deck.py $BASE $RES/decks/LIN_N$N.nml \
  "regime='LIN_N$N'" "out_dir='$RES/lin/LIN_N$N'" nodes=$N n_riser=$N initial_u_file="'$RES/ic/U_N${N}_dp0.txt'" time_dim=1.0
cd $RES/lin
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
( time PRIMS_LINEARIZATION_OUT=$RES/lin/LIN_N$N.bin $RES/bin/prims_f_lin_dirty $RES/decks/LIN_N$N.nml ) > $RES/lin/LIN_N$N.log 2>&1
tail -6 $RES/lin/LIN_N$N.log; ls -la $RES/lin/LIN_N$N.bin
