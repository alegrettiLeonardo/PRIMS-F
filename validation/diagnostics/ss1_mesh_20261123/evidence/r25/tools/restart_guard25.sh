#!/bin/bash
# stop hung helper scripts and the production guard25 (exact command-line match), install the new guard/slot, restart
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r25
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25
for p in $(pgrep -f 'scratchpad/r25/(fix_guard_rate|start_guard25)\.sh'); do [ $p != $$ ] && kill $p 2>/dev/null && echo "stopped helper $p"; done
for p in $(pgrep -f '^bash .*r25/guard25.sh .*r25/guard bin/prims_f'); do kill $p && echo "stopped guard $p"; done
sleep 1
cp $S/guard25.sh $S/slot25.sh $Q/; cp $S/slot25.sh $Q/jobs/
cd $Q; setsid nohup bash $Q/guard25.sh $Q/guard bin/prims_f > $Q/guard/guard.out 2>&1 < /dev/null &
sleep 8
pgrep -af '^bash .*guard25.sh' | cut -c1-120
echo "MAXRUN $(cat $Q/guard/MAXRUN) MAXHEAVY $(cat $Q/guard/MAXHEAVY) MAXLIGHT $(cat $Q/guard/MAXLIGHT)"; tail -1 $Q/guard/samples.tsv
