#!/bin/bash
# launch the DOE queue detached (refuses if already running)
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r25
J=${1:-doe25}
pgrep -f "[j]obs/$J.sh" > /dev/null && { echo "$J already running"; pgrep -af "[j]obs/$J.sh"; exit 0; }
cp $S/$J.sh $Q/jobs/; cd $Q
setsid nohup bash $Q/jobs/$J.sh > $Q/logs/$J.out 2>&1 < /dev/null &
sleep 5; pgrep -af "[j]obs/$J.sh" | cut -c1-100; ls $Q/logs | grep -E '^(E[3-7]|S6)' | head
