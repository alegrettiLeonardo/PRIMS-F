#!/bin/bash
# builds $Q/final272.sh from the R27.1 regression script (same checks; R27.2 directories and binaries) and launches it
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272; Q1=$RES/r271
sed -e 's#Q=\$RES/r271;#Q=$RES/r272;#' \
    -e 's#final_r271#final_r272#g' -e 's#prims_f_r271_final#prims_f_r272_final#g' \
    -e 's#\$Q/rerun271.sh#$Q/rerun272.sh#g' -e 's#BIN271=#BIN272=#g' -e 's#RUNS271=#RUNS272=#g' \
    -e 's#ID271_#ID272_#g' -e 's#round 27.1 final regression#round 27.2 final regression#' \
    -e 's#^echo "prims_f_r271b (fixtures).*#echo "prims_f_r272b (round runs) $(sha256sum $RES/bin/prims_f_r272b | cut -c1-64)"#' \
    $Q1/final271.sh > $Q/final272.sh
grep -n "r271" $Q/final272.sh | cut -c1-160 | head -12
bash -n $Q/final272.sh && echo "syntax ok"
mkdir -p $Q/fruns $Q/fdecks
cd $Q
if ! pgrep -f "r272/final272.sh" > /dev/null && [ ! -f $Q/logs/final272.DONE ]; then
  setsid nohup bash -c "G27=$Q/guard bash $Q/slot27b.sh SEQ 200 bash $Q/final272.sh > $Q/logs/final272.out 2>&1; date > $Q/logs/final272.DONE" > /dev/null 2>&1 < /dev/null &
  sleep 3
fi
pgrep -af "final272" | cut -c1-120
