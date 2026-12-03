#!/bin/bash
# R27.7 queue 1: DYNAMIC_BURR + SUBCELL fixtures at the T3C05 critical window, then the bitwise regression of the
# R27.7 binary with default options against the frozen R27.6 baseline (QR_k_* = 485ac47 = 2665d7d solver).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r277/tools/env277.sh
O=$Q/logs/q1.log
export BIN=${BIN:?}
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $O
run() { wait_launch || { echo "$(date +%T) $2 refused: $(may_launch)" >> $O; return; }; WALL=${WALL:-3600} bash $T/rerun276.sh "$@"; echo "$(date +%T) $2: $(grep -E '^status=|reached_time_s|regime_|termination' $Q/runs/$2/run_status.txt | tr '\n' ' ')" >> $O; }
SK="stratified_stability='BARNEA1991'"
run $RES/r275/runs/X_T3C05_IM F_D111_T3C05_IM_B3 "$SK" $(dyn 3)
run $RES/r275/runs/X_T3C05_IM F_D111_T3C05_IM_B2 "$SK" $(dyn 2)
P="r276/runs/QR_k_STEP60:QR_a_STEP60 r276/runs/QR_k_R27:QR_a_R27 r276/runs/QR_k_C110SL:QR_a_C110SL r276/runs/QR_k_LQ:QR_a_LQ r276/runs/QR_k_GFR_T4C06:QR_a_GFR_T4C06 r276/runs/QR_k_GFR_T4C01:QR_a_GFR_T4C01 r276/runs/QR_k_GFH_T3C05:QR_a_GFH_T3C05 r276/runs/QR_k_T3C02_H:QR_a_T3C02_H"
bash $T/qreg276.sh $BIN a $P
date > $Q/logs/q1.DONE
