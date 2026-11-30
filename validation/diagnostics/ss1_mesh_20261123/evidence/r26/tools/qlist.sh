#!/bin/bash
# list job files whose run id has no run directory yet (not started), with class and estimate
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
for f in $(ls -tr $Q/jobs/*.sh); do
  id=$(basename $f .sh)
  ids=$(grep -o '\(rerun26\|resume26\)\.sh [^ ]* [A-Za-z0-9_]*' $f | awk '{print $3}' | sort -u)
  [ -z "$ids" ] && ids=$id
  for r in $ids; do
    [ -d $Q/runs/$r ] && continue
    grep -q "^$r$" $Q/incidents/dequeued_ids.txt 2>/dev/null && continue
    est=$(grep -o -m1 '\(slot\|priority\)26.sh [A-Z]* [0-9]*' $f | awk '{print $2, $3}')
    echo "PENDING $r ($id) $est"
  done
done
echo "-- waiters:"; pgrep -af '[s]lot26.sh|[p]riority26.sh' | grep -o '\(rerun26\|resume26\)\.sh [^ ]* [A-Za-z0-9_]*' | awk '{print $3}' | sort | uniq -c | head -40
cat $Q/incidents/dequeued.txt 2>/dev/null | head
