#!/bin/bash
# usage: slot26.sh HEAVY|MEDIUM|LIGHT EST_MB command...
# Launch when (a) solver processes < guard MAXRUN (LIGHT: MAXLIGHT), (b) HEAVY: live heavy campaigns < MAXHEAVY (0/1),
# (c) no STOP file. Serialized by a lock held until the new solver process is visible. The raw-output estimate EST_MB is
# registered in $G/running/<pid>.est_mb for the guard budget while the command runs. When the command returns, the run
# directory named by the last 'ID' word of the command is NOT touched here (compaction is a separate verified step).
G=${G26:-~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/guard}; cls=$1; estmb=$2; shift 2
mkdir -p $G/heavy $G/running; exec 9> $G/launch.lock
nheavy() { local c=0; for f in $G/heavy/*; do [ -f "$f" ] && kill -0 $(basename $f) 2>/dev/null && c=$((c+1)); done; echo $c; }
while true; do
  { [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ]; } && { sleep 60; continue; }
  pgrep -f '[g]uard26.sh' > /dev/null || { sleep 30; continue; }        # never launch without a live guard
  flock 9
  n=$(pgrep -c -f "^[^ ]*bin/prims_f"); mx=$(cat $G/MAXRUN 2>/dev/null || echo 0)
  [ "$cls" = LIGHT ] && mx=$(cat $G/MAXLIGHT 2>/dev/null || echo 0); [ "$mx" -gt 4 ] && mx=4
  mh=$(cat $G/MAXHEAVY 2>/dev/null || echo 0); h=$(nheavy)
  if [ "$n" -lt "$mx" ] && { [ "$cls" != HEAVY ] || [ "$h" -lt "$mh" ]; }; then break; fi
  flock -u 9; sleep 20
done
( "$@" ) 9>&- &
pid=$!
echo $estmb > $G/running/$pid.est_mb
[ "$cls" = HEAVY ] && echo "$(date -Is) $*" > $G/heavy/$pid
for i in $(seq 1 30); do [ "$(pgrep -c -f "^[^ ]*bin/prims_f")" -gt "$n" ] && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
flock -u 9; exec 9>&-
wait $pid; rc=$?
rm -f $G/running/$pid.est_mb; [ -f $G/heavy/$pid ] && mv $G/heavy/$pid $G/heavy/done.$pid
exit $rc
