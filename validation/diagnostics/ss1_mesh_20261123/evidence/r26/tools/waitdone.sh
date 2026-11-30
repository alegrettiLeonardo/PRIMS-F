#!/bin/bash
exec < /dev/null
O=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/final_r26; end=$(( $(date +%s) + ${1:-90} * 60 ))
while [ ! -f $O/DONE ] && [ $(date +%s) -lt $end ]; do sleep 60; done
date +%H:%M; [ -f $O/DONE ] && echo DONE || echo TIMEOUT; tail -n +41 $O/summary.txt
