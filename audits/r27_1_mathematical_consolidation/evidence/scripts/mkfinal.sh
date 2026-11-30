#!/bin/bash
# builds $Q/final271.sh from the R27 regression script (same checks, R27.1 directories and binary) and prints what it needs
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r271; QO=$RES/r27
sed -e 's#Q=\$RES/r27;#Q=$RES/r271;#' \
    -e 's#final_r27#final_r271#g' -e 's#prims_f_r27_final#prims_f_r271_final#g' \
    -e 's#\$Q/decks/FA_T3C05#$RES/r27/decks/FA_T3C05#g' -e 's#\$Q/rerun27.sh#$Q/rerun271.sh#g' -e 's#BIN27=#BIN271=#g' \
    -e 's#ID27_#ID271_#g' -e 's#round 27 final regression#round 27.1 final regression#' \
    -e 's#^echo "prims_f_r27e (campaign).*#echo "prims_f_r271b (fixtures) $(sha256sum $RES/bin/prims_f_r271b | cut -c1-64)"#' \
    $QO/final27.sh > $Q/final271.sh
echo "== diff"; diff $QO/final27.sh $Q/final271.sh | cut -c1-200 | head -60
echo "== line 67"; sed -n '67p' $Q/final271.sh | cut -c1-300
echo "== slot"; head -14 $Q/slot27b.sh | cut -c1-220
echo "== rerun271"; cut -c1-330 $Q/rerun271.sh
echo "== rerun21"; grep -n "RUNS\|BIN" $RES/r22/rerun21.sh | cut -c1-240 | head
echo "== git"; git -C ~/Documentos/PRIMS-F-ss1-mesh-20261123 status --short | head; git -C ~/Documentos/PRIMS-F-ss1-mesh-20261123 log --oneline | head -2
