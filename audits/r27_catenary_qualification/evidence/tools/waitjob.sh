#!/bin/bash
# usage: waitjob.sh SCRIPT_BASENAME MAX_SECONDS  -> returns when no 'bash .../SCRIPT_BASENAME' process remains or timeout
n=$1; m=${2:-500}; t0=$(date +%s)
while pgrep -f "[b]ash .*/$n" > /dev/null; do
  [ $(( $(date +%s) - t0 )) -ge $m ] && { echo "still running after $m s"; exit 1; }
  sleep 10
done
echo "finished ($(( $(date +%s) - t0 )) s)"
