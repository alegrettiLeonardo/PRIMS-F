#!/bin/bash
# wait until every run given has a run_status termination line or is missing for good (max 5 h); report guard stops
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25; end=$(( $(date +%s) + 18000 ))
while [ $(date +%s) -lt $end ]; do
  left=0; for r in "$@"; do grep -q termination_reason $Q/runs/$r/run_status.txt 2>/dev/null || left=$((left+1)); done
  [ $left = 0 ] && break
  ls $Q/guard/STOP_PREVENTIVE $Q/guard/STOP_EMERGENCY 2>/dev/null && { echo "GUARD STOP present"; break; }
  pgrep -f 'slot25.sh|bin/prims_f' > /dev/null || { echo "nothing running or queued"; break; }
  sleep 120
done
date -Is; for r in "$@"; do printf '%-12s %s\n' $r "$(grep -h -E 'termination_reason' $Q/runs/$r/run_status.txt 2>/dev/null | tr -d '\n')"; done
tail -1 $Q/guard/samples.tsv | cut -f1,2,7,13-16
