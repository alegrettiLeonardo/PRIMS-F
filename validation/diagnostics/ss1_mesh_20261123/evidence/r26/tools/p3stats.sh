#!/bin/bash
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $S/r26_p3stats.py $A/
P=""; for d in $Q/runs/P3T_* $Q/runs/G26_E_N51 $Q/runs/G26X_E_N51 $RES/r23/runs/S2_H_N101 $RES/r24/runs/S3_H_N201 $RES/r23/runs/BCREF_E_N51; do [ -f $d/run_status.txt ] && P="$P $(basename $d)=$d"; done
cd $A && python3 r26_p3stats.py $A/p3_stats.json $P
