#!/bin/bash
# usage: slot.sh command...   runs the command in the foreground once (a) fewer than 4 PRIMS-F solver processes run in
# total (global limit, campaign queue included), (b) fewer than 2 processes of the R24 binaries run (the convergence
# queue keeps at most 2), and no guard PAUSE/STOP exists. Check and launch are serialized with a lock file.
G=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/guard
exec 9> $G/launch.lock
while true; do
  [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ] && { echo "guard stop: not launched"; exit 1; }
  flock 9
  n=$(pgrep -c -f "^[^ ]*bin/prims_f"); m=$(pgrep -c -f "^[^ ]*bin/prims_f_r24")
  if [ "$n" -lt 4 ] && [ "$m" -lt 2 ] && [ ! -f $G/PAUSE ]; then break; fi
  flock -u 9; sleep 15
done
# keep the lock until the solver process of this command is visible (preflight takes a few seconds)
( "$@" ) 9>&- &
pid=$!
for i in $(seq 1 30); do [ "$(pgrep -c -f "^[^ ]*bin/prims_f_r24")" -gt "$m" ] && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
flock -u 9; exec 9>&-
wait $pid
