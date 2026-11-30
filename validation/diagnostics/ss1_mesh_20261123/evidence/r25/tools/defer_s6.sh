#!/bin/bash
# stop the WAITING launchers (slot25.sh, no solver started yet) of the S6_* sensitivity runs so that E3-E7 run first;
# running solvers are never touched. The deferred runs are relaunched by doe25b.sh.
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25
for p in $(pgrep -f 'slot25.sh LIGHT bash .*rerun.sh .* S6_'); do
  id=$(tr '\0' ' ' < /proc/$p/cmdline | grep -o 'S6_[A-Z0-9]*' | head -1)
  if [ -e $Q/runs/$id.stdout ] || pgrep -f "[d]ecks/$id.nml" > /dev/null; then echo "running, kept: $id"; continue; fi
  kill $p && echo "deferred: $id (launcher $p)"
done
sleep 1; pgrep -af 'slot25.sh LIGHT' | grep -o 'rerun.sh [^ ]* [A-Z0-9_]*' | awk '{print $3}' | sort | tr '\n' ' '; echo
