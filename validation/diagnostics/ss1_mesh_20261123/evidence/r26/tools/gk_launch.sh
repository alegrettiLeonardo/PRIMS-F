#!/bin/bash
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $S/gk_test.sh $Q/gk_test.sh
setsid nohup bash $Q/gk_test.sh > $Q/guard_test/gk_test.out 2>&1 < /dev/null &
sleep 15; pgrep -af '[g]k_test.sh'; pgrep -af '^[^ ]*bin/prims_f' | cut -c1-150; cat $Q/guard_test/VERDICT.txt; tail -3 $Q/logs/qGK_REF.log
