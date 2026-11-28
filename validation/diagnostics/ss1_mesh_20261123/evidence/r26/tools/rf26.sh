#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; O=$Q/final_r26
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
for p in $(pgrep -f 'bash /home/[^ ]*/r26/final26.sh'); do kill $p; done
for p in $(pgrep -f 'slot26.sh LIGHT 20 .*R6w_'); do kill $p; done
sleep 1; pgrep -af 'r26/final26.sh|R6w_' | grep -v pgrep | head -3; cat $O/summary_head.txt | wc -l
cp $S/final26.sh $Q/final26.sh
setsid nohup bash $Q/final26.sh > $Q/logs/final26.log 2>&1 < /dev/null &
sleep 5; pgrep -af 'r26/final26.sh|priority26.sh 20 .*R6w' | cut -c1-160 | head -4
