#!/bin/bash
# wait MIN minutes (or until no solver and no queued job remain), then print a compact status
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; max=${1:-90}
end=$(( $(date +%s) + max * 60 ))
while [ $(date +%s) -lt $end ]; do
  n=$(pgrep -c -f '^[^ ]*bin/prims_f'); w=$(pgrep -c -f '[s]lot26.sh|[p]riority26.sh')
  [ "$n" = 0 ] && [ "$w" = 0 ] && { echo "ALL IDLE"; break; }
  sleep 60
done
date +%H:%M; echo "solvers $(pgrep -c -f '^[^ ]*bin/prims_f') waiters $(pgrep -c -f '[s]lot26.sh|[p]riority26.sh')"
tail -16 $Q/logs/finished.log; tail -4 $Q/logs/autolin.log; tail -1 $Q/guard/samples.tsv | cut -f1,2,12,13
