#!/bin/bash
# usage: priority26.sh EST_MB command...   priority launch: holds the launch lock (queued slot26 waiters block on it)
# until a slot is free under the SAME caps (solvers < MAXLIGHT <= 4, no STOP file, live guard), starts the command,
# releases the lock once the solver is visible, then waits for the command. Never exceeds the 4-run limit.
G=${G26:-~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/guard}; estmb=$1; shift
mkdir -p $G/running; exec 9> $G/launch.lock; flock 9
while true; do
  if [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ] || ! pgrep -f '[g]uard26.sh' > /dev/null; then sleep 30; continue; fi
  n=$(pgrep -c -f "^[^ ]*bin/prims_f"); mx=$(cat $G/MAXLIGHT 2>/dev/null || echo 0); [ "$mx" -gt 4 ] && mx=4
  [ "$n" -lt "$mx" ] && break; sleep 10
done
( "$@" ) 9>&- &
pid=$!; echo $estmb > $G/running/$pid.est_mb
for i in $(seq 1 30); do [ "$(pgrep -c -f "^[^ ]*bin/prims_f")" -gt "$n" ] && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
flock -u 9; exec 9>&-
wait $pid; rc=$?; rm -f $G/running/$pid.est_mb; exit $rc
