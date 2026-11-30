#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
echo "now $(date +%H:%M:%S)"; df -h /mnt/c | tail -1; df -h / | tail -1
head -1 $Q/guard/samples.tsv | cut -f1-12
awk -F'\t' 'NR>1' $Q/guard/samples.tsv | tail -40 | cut -f1-13 | awk 'NR%2==1'
cat $Q/guard/STOP_EMERGENCY; cat $Q/guard/aux_kills.log 2>/dev/null | tail -3; cat $Q/guard/pf_alarm.log 2>/dev/null | tail -3
du -sh $Q/runs 2>/dev/null; du -sh ~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27 2>/dev/null
ls -la /mnt/c/pagefile.sys 2>/dev/null
