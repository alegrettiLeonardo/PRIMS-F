#!/bin/bash
# usage: runq.sh NAME NPAR   jobs/NAME.list, at most NPAR at a time; a job starts only when disk_ok and no PAUSE
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23
while read -r j; do
  until [ $(pgrep -fc "^bash $Q/jobs/.*\.sh$") -lt $2 ] && [ ! -f $Q/PAUSE ] && bash $Q/disk_ok.sh; do [ -f $Q/DISK_STOP ] && exit 1; sleep 20; done
  setsid bash $j > /dev/null 2>&1 < /dev/null &
  sleep 5
done < $Q/jobs/$1.list
wait; while pgrep -f "^bash $Q/jobs/.*\.sh$" > /dev/null; do sleep 30; done; date > $Q/jobs/$1.DONE
