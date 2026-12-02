#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
head -1 $Q/guard/samples.tsv | cut -f1,2,5,6,7,8,12,13,16
awk -F'\t' 'NR>1' $Q/guard/samples.tsv | tail -26 | awk 'NR%2==0' | cut -f1,2,5,6,7,8,12,13,16
cat $Q/guard/STOP_* ; cat $Q/guard/pf_alarm.log 2>/dev/null | tail -3
free -m | head -2
