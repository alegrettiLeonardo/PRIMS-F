#!/bin/bash
# usage: bg.sh NAME script.sh [args]  -> detached background job, log in r27/logs/NAME.bg.log
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; n=$1; shift
setsid nohup bash "$@" > $Q/logs/$n.bg.log 2>&1 < /dev/null &
sleep 3; pgrep -af "[b]ash $1" | head -2; echo "started $n"
