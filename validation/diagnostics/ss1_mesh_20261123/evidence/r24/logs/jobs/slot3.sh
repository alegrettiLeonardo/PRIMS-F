#!/bin/bash
# usage: slot3.sh command...   launch when fewer solver processes run than the guard's MAXRUN (4 normally, 2 under
# pagefile risk, 0 when even the worst observed rate does not fit), at most 2 of the R24 binaries, no STOP; serialized
# with the shared lock; the lock is held until the new solver process is visible.
G=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/guard
exec 9> $G/launch.lock
while true; do
  [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ] && { sleep 60; continue; }
  flock 9
  n=$(pgrep -c -f "^[^ ]*bin/prims_f"); m=$(pgrep -c -f "^[^ ]*bin/prims_f_r24")
  mx=$(cat $G/MAXRUN 2>/dev/null || echo 0); [ "$mx" -gt 4 ] && mx=4
  if [ "$n" -lt "$mx" ] && [ "$m" -lt 2 ]; then break; fi
  flock -u 9; sleep 20
done
( "$@" ) 9>&- &
pid=$!
for i in $(seq 1 30); do [ "$(pgrep -c -f "^[^ ]*bin/prims_f")" -gt "$n" ] && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
flock -u 9; exec 9>&-
wait $pid
