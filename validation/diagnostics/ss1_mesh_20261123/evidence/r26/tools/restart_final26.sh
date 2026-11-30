#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; O=$Q/final_r26
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
head -7 $O/summary.txt > $O/summary_head.txt; cat $O/summary_head.txt
pkill -f '[f]inal26.sh'; sleep 1; for p in $(pgrep -f 'slot26.sh LIGHT 20 .*R6w_DEFAULT'); do kill $p; done; sleep 1
pgrep -af 'R6w_DEFAULT|final26' | grep -v pgrep | head -3
cp $S/final26.sh $Q/final26.sh
setsid nohup bash $Q/final26.sh > $Q/logs/final26.log 2>&1 < /dev/null &
sleep 5; pgrep -af '[f]inal26.sh|[p]riority26.sh 20' | cut -c1-150 | head -4
