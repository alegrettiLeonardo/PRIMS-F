#!/bin/bash
# R27.6 (replaces q10): (1) exact rerun of the R27.5 T3C11 window A2_T3C11 with the FINAL R27.5 binary (f6309fa,
# prims_f_r275_i) and the original deck, no new option -- the R27.5 runs A_T3C11/A2_T3C11 were terminated and used
# intermediate binaries; (2) extended MONOTONE window to 330 s; (3) extended default window to 330 s.
exec < /dev/null
T=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
. $T/env276.sh
O=$Q/logs/q8.log
while [ ! -f $Q/logs/q8.DONE ]; do sleep 30; done
st() { echo "$(date +%T) $1: $(grep -E '^status=|reached_time_s|stratified_complex' $Q/runs/$1/run_status.txt | tr '\n' ' ')" >> $O; }
export BIN=$RES/bin/prims_f_r275_i
wait_launch && WALL=3600 bash $T/rerun276.sh $RES/r275/runs/A2_T3C11 R_T3C11_A2_i; st R_T3C11_A2_i
export BIN=$RES/bin/prims_f_r276_k
wait_launch && WALL=14000 bash $T/rerun276.sh $RES/r275/runs/A2_T3C11 E_T3C11_330 "stratified_stability='BARNEA1991'" \
  "interfacial_velocity_transition='MONOTONE'" "time_dim=330"; st E_T3C11_330
wait_launch && WALL=14000 bash $T/rerun276.sh $RES/r275/runs/A2_T3C11 D_T3C11_330 "stratified_stability='BARNEA1991'" \
  "time_dim=330"; st D_T3C11_330
date > $Q/logs/q10.DONE
