#!/bin/bash
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
bash $S/harvest.sh > $A/harvest_final.txt 2>&1
bash $S/nlt.sh > $A/nl_summary.txt 2>&1; cat $A/nl_summary.txt
cd $A && python3 r26_lintab.py $Q/linmap $A/case_matrix.json $A/lin_summary.json > $A/lin_summary.txt 2>&1; grep agreement $A/lin_summary.txt
bash $S/mapfig.sh
python3 r26_p3stats.py $A/p3_stats.json $(for d in $Q/runs/P3T_M* $Q/runs/P3T_E51_dt0625 $Q/runs/P3T_E51_dt03 $A/stitched/P3T_E51_dt015 $Q/runs/P3T_R101_dt125 $RES/r23/runs/S2_H_N101 $RES/r24/runs/S3_H_N201 $RES/r24/runs/S3_F_N201; do echo "$(basename $d)=$d"; done) > $A/p3_stats.txt 2>&1
python3 r26_conv.py $A/conv_all.json 250 $(for d in $Q/runs/P3T_M* $Q/runs/P3T_E51_dt0625 $Q/runs/P3T_E51_dt03 $A/stitched/P3T_E51_dt015 $Q/runs/P3T_R101_dt125 $RES/r23/runs/S2_H_N101 $RES/r24/runs/S3_H_N201 $RES/r24/runs/S3_F_N201 $Q/runs/G26X_E_N51 $A/stitched/G26_E_N51 $Q/runs/G26_E_N101 $Q/runs/G26_E_N201 $RES/r22/runs/S_E_N101 $RES/r23/runs/S_E_N201 $RES/r23/runs/BCREF_E_N51 $Q/runs/M26_T3C02 $Q/runs/P16N_BEN_X $Q/runs/P16N_BHAGWAT_X; do echo "$(basename $d)=$d"; done) > $A/conv_all.txt 2>&1
cat $A/conv_all.txt
grep -c . $A/map_class.txt
