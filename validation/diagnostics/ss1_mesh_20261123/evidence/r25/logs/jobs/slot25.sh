#!/bin/bash
# usage: slot25.sh HEAVY|LIGHT command...
# Launch when (a) all solver processes < guard MAXRUN (4 / 2 under pagefile risk / 0), (b) for HEAVY: live heavy
# campaigns < guard MAXHEAVY (1 / 0), (c) no STOP file. Serialized by the shared lock, held until the new solver
# process is visible. Heavy campaigns are registered in $G/heavy/<pid> (removed when the command returns).
G=${G25:-~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25/guard}; cls=$1; shift
mkdir -p $G/heavy; exec 9> $G/launch.lock
nheavy() { local c=0; for f in $G/heavy/*; do [ -f "$f" ] && kill -0 $(basename $f) 2>/dev/null && c=$((c+1)); done; echo $c; }
while true; do
  [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ] && { sleep 60; continue; }
  flock 9
  n=$(pgrep -c -f "^[^ ]*bin/prims_f"); mx=$(cat $G/MAXRUN 2>/dev/null || echo 0)
  [ "$cls" = LIGHT ] && mx=$(cat $G/MAXLIGHT 2>/dev/null || echo 0); [ "$mx" -gt 4 ] && mx=4
  mh=$(cat $G/MAXHEAVY 2>/dev/null || echo 0); h=$(nheavy)
  if [ "$n" -lt "$mx" ] && { [ "$cls" != HEAVY ] || [ "$h" -lt "$mh" ]; }; then break; fi
  flock -u 9; sleep 20
done
( "$@" ) 9>&- &
pid=$!
[ "$cls" = HEAVY ] && echo "$(date -Is) $*" > $G/heavy/$pid
for i in $(seq 1 30); do [ "$(pgrep -c -f "^[^ ]*bin/prims_f")" -gt "$n" ] && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
flock -u 9; exec 9>&-
wait $pid; rc=$?
[ -f $G/heavy/$pid ] && mv $G/heavy/$pid $G/heavy/done.$pid
exit $rc
