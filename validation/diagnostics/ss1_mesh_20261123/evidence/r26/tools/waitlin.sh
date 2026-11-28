#!/bin/bash
# wait until the linear map is done (or MAX minutes), then print a short campaign status
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; max=${1:-120}
end=$(( $(date +%s) + max * 60 ))
while [ $(date +%s) -lt $end ]; do grep -q 'LINMAP DONE' $Q/linmap/progress.txt 2>/dev/null && break; sleep 60; done
date +%H:%M; grep -c . $Q/linmap/progress.txt; tail -1 $Q/linmap/progress.txt | cut -c1-80
tail -12 $Q/logs/finished.log; cat $Q/logs/autolin.log | tail -5
tail -1 $Q/guard/samples.tsv | cut -f1,2,12,13
