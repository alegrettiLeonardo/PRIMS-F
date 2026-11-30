#!/bin/bash
# usage: waitfor.sh MAX_MIN ID [ID ...]  -- returns when every ID is in logs/finished.log (or after MAX_MIN minutes)
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; max=$1; shift
end=$(( $(date +%s) + max * 60 ))
while [ $(date +%s) -lt $end ]; do
  ok=1; for id in "$@"; do grep -q " $id exit" $Q/logs/finished.log 2>/dev/null || { ok=0; break; }; done
  [ $ok = 1 ] && { echo "ALL DONE $(date +%H:%M:%S)"; break; }
  sleep 30
done
for id in "$@"; do grep " $id exit" $Q/logs/finished.log | tail -1 || echo "$id not finished"; done
grep -a -h '^termination_reason\|^reached_time_s' $(for id in "$@"; do echo $Q/runs/$id/run_status.txt; done) 2>/dev/null | paste - - | head -12
