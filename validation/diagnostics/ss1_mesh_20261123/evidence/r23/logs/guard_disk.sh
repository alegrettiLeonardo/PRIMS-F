#!/bin/bash
# R23 disk guard: logs C: free every 45 s; below 12 GiB writes PAUSE (queues start nothing new); below 5 GiB (emergency
# floor) stops every PRIMS-F solver and queue and writes DISK_STOP.
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23
while true; do a=$(df --output=avail -BM /mnt/c | tail -1 | tr -dc 0-9); echo "$(date +%H:%M:%S) C: free ${a} MB" > $Q/DISK_FREE.txt
  [ "$a" -lt 12288 ] && touch $Q/PAUSE || rm -f $Q/PAUSE
  if [ "$a" -lt 5120 ]; then pkill -f "bin/prims_f"; pkill -f runq.sh; date > $Q/DISK_STOP; exit 1; fi; sleep 45; done
