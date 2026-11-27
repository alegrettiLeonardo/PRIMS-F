#!/bin/bash
# usage: slot2.sh command...   like slot.sh, plus: while the convergence queue (camp1b, at most 1 job) has nothing
# running, one of the 4 global slots stays free for it (its runner does not take the lock). R24-binary runs <= 2.
G=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/guard
exec 9> $G/launch.lock
while true; do
  [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ] && { echo "guard stop: not launched"; exit 1; }
  flock 9
  n=$(pgrep -c -f "^[^ ]*bin/prims_f"); m=$(pgrep -c -f "^[^ ]*bin/prims_f_r24")
  c=$(pgrep -c -f "^[^ ]*bin/prims_f.*decks/(T4_F|H2_F|S3_H|N4_E|P04_|T4_E|S3_F)")
  r24=1; [ "${SLOT_R24:-1}" = 1 ] && [ "$m" -ge 2 ] && r24=0
  if [ "$n" -lt 4 ] && { [ "$c" -ge 1 ] || [ "$n" -lt 3 ]; } && [ $r24 = 1 ] && [ ! -f $G/PAUSE ]; then break; fi
  flock -u 9; sleep 15
done
( "$@" ) 9>&- &
pid=$!
for i in $(seq 1 30); do [ "$(pgrep -c -f "^[^ ]*bin/prims_f")" -gt "$n" ] && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
flock -u 9; exec 9>&-
wait $pid
