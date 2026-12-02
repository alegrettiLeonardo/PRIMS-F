#!/bin/bash
# usage: slot27b.sh HEAVY|MEDIUM|LIGHT|SEQ EST_MB command...
# R27 semaphore (max 4 simultaneous solver runs INCLUDING sequential jobs). Occupancy = live sequential tokens
# ($G/seq/<pid>, one per SEQ job whether or not its current solver is running, so a sequential chain never
# overshoots between two of its runs) + solver processes that do not descend from a token. Launch when
# occupancy < MAXRUN (LIGHT/SEQ: MAXLIGHT), HEAVY also needs live heavy < MAXHEAVY, no STOP file, live guard.
# Serialized by the launch lock held until the new solver (or the SEQ token) is visible.
G=${G27:-~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/guard}; cls=$1; estmb=$2; shift 2
mkdir -p $G/heavy $G/running $G/seq; exec 9> $G/launch.lock
nheavy() { local c=0; for f in $G/heavy/*; do [ -f "$f" ] && kill -0 $(basename $f) 2>/dev/null && c=$((c+1)); done; echo $c; }
occ() { local s=0 f p a i
  for f in $G/seq/*; do [ -f "$f" ] || continue; p=$(basename $f); kill -0 $p 2>/dev/null && s=$((s+1)) || rm -f $f; done
  for p in $(pgrep -f "^[^ ]*bin/prims_f"); do
    a=$p; for i in $(seq 1 25); do a=$(awk '{print $4}' /proc/$a/stat 2>/dev/null); [ -z "$a" ] || [ "$a" -le 1 ] && break; [ -f $G/seq/$a ] && { a=SEQ; break; }; done
    [ "$a" = SEQ ] || s=$((s+1))
  done; echo $s; }
while true; do
  { [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ]; } && { sleep 60; continue; }
  pgrep -f '[g]uard27.sh' > /dev/null || { sleep 30; continue; }
  flock 9
  n=$(occ); mx=$(cat $G/MAXRUN 2>/dev/null || echo 0)
  { [ "$cls" = LIGHT ] || [ "$cls" = SEQ ]; } && mx=$(cat $G/MAXLIGHT 2>/dev/null || echo 0); [ "$mx" -gt 4 ] && mx=4
  mh=$(cat $G/MAXHEAVY 2>/dev/null || echo 0); h=$(nheavy)
  if [ "$n" -lt "$mx" ] && { [ "$cls" != HEAVY ] || [ "$h" -lt "$mh" ]; }; then break; fi
  flock -u 9; sleep 20
done
( "$@" ) 9>&- &
pid=$!
echo $estmb > $G/running/$pid.est_mb
if [ "$cls" = SEQ ]; then echo "$(date -Is) $*" > $G/seq/$pid
else
  [ "$cls" = HEAVY ] && echo "$(date -Is) $*" > $G/heavy/$pid
  for i in $(seq 1 30); do [ "$(occ)" -gt "$n" ] && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
fi
flock -u 9; exec 9>&-
wait $pid; rc=$?
rm -f $G/running/$pid.est_mb $G/seq/$pid; [ -f $G/heavy/$pid ] && mv $G/heavy/$pid $G/heavy/done.$pid
exit $rc
