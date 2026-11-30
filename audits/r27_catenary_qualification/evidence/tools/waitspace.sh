#!/bin/bash
# usage: waitspace.sh MIN_MB MAX_SECONDS -> prints C: free every 60 s; exits 0 when free >= MIN_MB, 1 on timeout
m=$1; T=${2:-540}; t0=$(date +%s)
while true; do
  a=$(df --output=avail -BM /mnt/c | tail -1 | tr -dc 0-9); echo "$(date +%H:%M:%S) C: free ${a} MB"
  [ "$a" -ge "$m" ] && exit 0
  [ $(( $(date +%s) - t0 )) -ge $T ] && exit 1
  sleep 60
done
