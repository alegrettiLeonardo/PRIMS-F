#!/bin/bash
# remove not-yet-started B27 jobs from the queue (their run dirs do not exist); never touches running solvers
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
for c in ${CASES:-T3C03 T4C04 T4C06}; do
  id=B27_$c
  [ -d $Q/runs/$id ] && { echo "$id already started: kept"; continue; }
  for p in $(pgrep -f "[j]obs/$id.sh"); do kill $p && echo "killed job script $p ($id)"; done
  for p in $(pgrep -f "[s]lot27b.sh MEDIUM 400 bash $Q/rerun27.sh .*M26_$c $id"); do kill $p && echo "killed slot waiter $p ($id)"; done
done
sleep 2; pgrep -af 'slot27b.sh' | grep -o 'B27_[A-Z0-9]*\|p[0-9]_[a-zA-Z0-9]*.sh' | sort | uniq -c
