#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $S/final26.sh $Q/final26.sh; bash -n $Q/final26.sh && echo "syntax ok"
setsid nohup bash $Q/final26.sh > $Q/logs/final26.log 2>&1 < /dev/null &
sleep 5; pgrep -af '[f]inal26.sh' | head -2
