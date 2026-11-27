#!/bin/bash
# wait for the final regression DONE marker (max 4 h); stop early on a guard STOP or if final25.sh is gone
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25; end=$(( $(date +%s) + 14400 ))
while [ $(date +%s) -lt $end ]; do
  [ -f $Q/final_r25/DONE ] && break
  ls $Q/guard/STOP_PREVENTIVE $Q/guard/STOP_EMERGENCY 2>/dev/null && { echo "GUARD STOP present"; break; }
  pgrep -f '[j]obs/final25.sh' > /dev/null || { echo "final25.sh not running"; break; }
  sleep 120
done
date -Is; cat $Q/final_r25/summary.txt
