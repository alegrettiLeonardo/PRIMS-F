#!/bin/bash
# R27.6 (replaces q11 after R_T3C11_A2_i): extended T3C11 windows to 330 s, default closure first, then MONOTONE.
exec < /dev/null
T=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
. $T/env276.sh
O=$Q/logs/q8.log
st() { echo "$(date +%T) $1: $(grep -E '^status=|reached_time_s|stratified_complex' $Q/runs/$1/run_status.txt | tr '\n' ' ')" >> $O; }
export BIN=$RES/bin/prims_f_r276_k
wait_launch && WALL=14000 bash $T/rerun276.sh $RES/r275/runs/A2_T3C11 D_T3C11_330 "stratified_stability='BARNEA1991'" \
  "time_dim=330"; st D_T3C11_330
wait_launch && WALL=14000 bash $T/rerun276.sh $RES/r275/runs/A2_T3C11 E2_T3C11_330 "stratified_stability='BARNEA1991'" \
  "interfacial_velocity_transition='MONOTONE'" "time_dim=330"; st E2_T3C11_330
date > $Q/logs/q10.DONE
