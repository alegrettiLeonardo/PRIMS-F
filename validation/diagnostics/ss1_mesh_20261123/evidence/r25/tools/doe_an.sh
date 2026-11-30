#!/bin/bash
# R25: cycle metrics of all finished E/S6 cases over 600-1014 s -> analysis/doe25.json (+ text table)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R=$Q/runs; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r25
A="E1=$RES/r24/runs/D1_CONST E2=$RES/r24/runs/D2_SEP E3=$R/E3_S104 E4=$R/E4_S101 E5=$R/E5_LC E6=$R/E6_LCPC E7=$R/E7_FULL"
for x in S6_V8 S6_V05 S6_GL50 S6_PONLY S6_PCFAST S6_LCKP05 S6_LCKP8 E7c_METER10 E7d_V02 E7e_DP20; do
  [ -f $R/$x/run_status.txt ] && grep -q COMPLETED $R/$x/run_status.txt && A="$A $x=$R/$x"; done
ls -d $RES/r24/runs/D2* | head -3
cd $S && nice -n 10 python3 -I $S/r25_doe.py $Q/analysis/doe25.json 600 1014 $A | tee $Q/analysis/doe25.txt
