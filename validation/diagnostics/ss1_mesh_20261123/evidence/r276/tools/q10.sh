#!/bin/bash
# R27.6: after q9, extended MONOTONE window of T3C11 from the A2 restart (R27.4 Z_T3C11_H) to 330 s, with the
# BARNEA1991 event rows (final binary), to observe the behaviour after 102.404 s over more than one cycle.
exec < /dev/null
T=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
. $T/env276.sh
O=$Q/logs/q8.log
while [ ! -f $Q/logs/q8.DONE ]; do sleep 30; done
export BIN=$RES/bin/prims_f_r276_k
wait_launch || { echo "$(date +%T) E_T3C11_330 refused: $(may_launch)" >> $O; exit 2; }
WALL=14000 bash $T/rerun276.sh $RES/r275/runs/A2_T3C11 E_T3C11_330 "stratified_stability='BARNEA1991'" \
  "interfacial_velocity_transition='MONOTONE'" "time_dim=330"
echo "$(date +%T) E_T3C11_330: $(grep -E '^status=|reached_time_s|stratified_complex' $Q/runs/E_T3C11_330/run_status.txt | tr '\n' ' ')" >> $O
date > $Q/logs/q10.DONE
