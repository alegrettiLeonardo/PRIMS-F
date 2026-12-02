#!/bin/bash
# R27.6 queue after qreg i: (1) bitwise regression of build_j (default options); (2) opt-in replays with stratified_stability
exec < /dev/null
T=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
. $T/env276.sh
while [ ! -f $Q/logs/qreg_i.DONE ]; do sleep 30; done
cp $Q/build_j/bin/prims_f $RES/bin/prims_f_r276_j
bash $T/qreg276.sh $RES/bin/prims_f_r276_j j
export BIN=$RES/bin/prims_f_r276_j
O=$Q/logs/q6.log
SK="stratified_stability='BARNEA1991'"
run() { wait_launch || { echo "$(date +%T) $2 refused: $(may_launch)" >> $O; return; }; WALL=${WALL:-7200} bash $T/rerun276.sh "$@"; echo "$(date +%T) $2: $(grep -E '^status=|reached_time_s|stratified_complex' $Q/runs/$2/run_status.txt | tr '\n' ' ')" >> $O; }
run $RES/r275/runs/X_T3C05_IM K_T3C05_IM "$SK"
run $RES/r275/runs/A2_T3C11 K_T3C11_A2 "$SK"
run $RES/r275/runs/X_T3C05_H2M K_T3C05_H2M "$SK"
run $RES/r275/runs/X_T3C05_H2M K_T3C05_H2M_IN "$SK" "$IN"
date > $Q/logs/q6.DONE
