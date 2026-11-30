#!/bin/bash
# usage: seq27.sh NAME script.sh [args]  -> detached sequential job occupying ONE semaphore token for its lifetime
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; n=$1; shift
setsid nohup bash $Q/slot27b.sh SEQ 200 bash "$@" > $Q/logs/$n.bg.log 2>&1 < /dev/null &
sleep 4; echo "seq job $n queued: $(pgrep -af "[s]lot27b.sh SEQ 200 bash $1" | head -1 | cut -c1-120)"
