#!/bin/bash
# use the worst 2-min-window rate learned by the R24 guard (same units as rate2min_MBps), restart guard25
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r25
echo "R24 learned worst rate: $(cat $RES/r24/guard/worst_rate_mbps)"; awk -F'\t' 'NR>1 && $9+0>m {m=$9; t=$1} END {print "max rate2min in R24 samples:", m, "at", t}' $RES/r24/guard/samples.tsv
for p in $(pgrep -f '^bash .*r25/guard25.sh .*r25/guard bin/prims_f'); do tr '\0' ' ' < /proc/$p/cmdline | grep -q 'r25/guard bin/prims_f' && kill $p && echo "stopped guard $p"; done
sleep 1
max=$(awk -F'\t' 'NR>1 && $9+0>m {m=$9} END {print m+0}' $RES/r24/guard/samples.tsv); l=$(cat $RES/r24/guard/worst_rate_mbps); [ $max -gt $l ] && l=$max
echo $l > $Q/guard/worst_rate_mbps; echo "R25 worst rate set to $l MB/s"
bash $S/start_guard25.sh | tail -3
