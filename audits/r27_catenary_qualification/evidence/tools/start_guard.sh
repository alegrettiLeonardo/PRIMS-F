#!/bin/bash
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
cp $S/guard27.sh $Q/guard27.sh; chmod +x $Q/guard27.sh
# re-test own-user restriction quickly
T=$Q/guard_test2; rm -rf $T; mkdir -p $T
GUARD_PERIOD=2 AUX_MAX_MB=200 setsid nohup bash $Q/guard27.sh $T > $T/guard.log 2>&1 < /dev/null &
gp=$!; sleep 5
python3 -c "import time; a=bytearray(300*1024*1024); time.sleep(30)" & pp=$!; sleep 7
kill -0 $pp 2>/dev/null && echo "AUX TEST FAIL" || echo "AUX TEST PASS"; cat $T/aux_kills.log; touch $T/GUARD_EXIT; sleep 3
pgrep -f '[g]uard27.sh' && echo "a guard still running"
rm -f $Q/guard/STOP_* $Q/guard/GUARD_EXIT
setsid nohup bash $Q/guard27.sh $Q/guard > $Q/guard/guard.log 2>&1 < /dev/null &
sleep 8; pgrep -af '[g]uard27.sh'; tail -2 $Q/guard/samples.tsv
