#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25
ls -dt $Q/runs/R5* 2>/dev/null | grep -v '\.' | head -20 | xargs -n1 basename | tr '\n' ' '; echo
pgrep -af 'slot25|run_preflight|check_|prims_f' | grep -v pgrep | cut -c1-160
ls $Q/final_r25; [ -f $Q/final_r25/DONE ] && echo DONE
tail -1 $Q/guard/samples.tsv | cut -f1,2,7,13-16
