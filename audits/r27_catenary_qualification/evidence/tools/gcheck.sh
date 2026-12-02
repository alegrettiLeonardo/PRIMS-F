#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
export COLUMNS=200
echo "now $(date +%H:%M:%S)"
tail -3 $Q/guard/samples.tsv | cut -f1-3,12,13,16
stat -c '%y' $Q/guard/samples.tsv $Q/guard/MAXRUN
tail -5 $Q/guard/guard.log
