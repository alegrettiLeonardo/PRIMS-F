#!/bin/bash
# usage: slotd.sh command...   diagnostic run (deck under r24/analysis): at most ONE diagnostic process, fewer than 4
# PRIMS-F solver processes in total (convergence queue <= 1, R24 campaign runs <= 2), same lock as slot.sh.
G=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/guard
exec 9> $G/launch.lock
while true; do
  [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ] && { echo "guard stop: not launched"; exit 1; }
  flock 9
  n=$(pgrep -c -f "^[^ ]*bin/prims_f"); d=$(pgrep -c -f "^[^ ]*bin/prims_f.*r24/analysis/")
  if [ "$n" -lt 4 ] && [ "$d" -lt 1 ] && [ ! -f $G/PAUSE ]; then break; fi
  flock -u 9; sleep 10
done
( "$@" ) 9>&- &
pid=$!
for i in $(seq 1 15); do [ "$(pgrep -c -f "^[^ ]*bin/prims_f.*r24/analysis/")" -gt "$d" ] && break; kill -0 $pid 2>/dev/null || break; sleep 1; done
flock -u 9; exec 9>&-
wait $pid
