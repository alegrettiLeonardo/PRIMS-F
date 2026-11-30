#!/bin/bash
# usage: slotc.sh command...   convergence-queue launcher: fewer than 4 solver processes in total, same lock as the
# other R24 launchers (no race), no PAUSE/STOP.
G=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/guard
exec 9> $G/launch.lock
while true; do
  [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ] && { echo "guard stop: not launched"; exit 1; }
  flock 9
  n=$(pgrep -c -f "^[^ ]*bin/prims_f")
  if [ "$n" -lt 4 ] && [ ! -f $G/PAUSE ]; then break; fi
  flock -u 9; sleep 20
done
( "$@" ) 9>&- &
pid=$!
for i in $(seq 1 30); do [ "$(pgrep -c -f "^[^ ]*bin/prims_f")" -gt "$n" ] && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
flock -u 9; exec 9>&-
wait $pid
