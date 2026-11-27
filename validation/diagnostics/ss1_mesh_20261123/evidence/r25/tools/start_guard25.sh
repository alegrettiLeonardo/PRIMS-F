#!/bin/bash
# start the production guard of R25 (monitors all PRIMS-F solvers); refuses if one is already running
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25
pgrep -f '[g]uard25.sh .*r25/guard ' > /dev/null && { echo "guard25 already running"; exit 0; }
cd $Q && setsid nohup bash $Q/guard25.sh $Q/guard bin/prims_f > $Q/guard/guard.out 2>&1 < /dev/null &
sleep 5; pgrep -af '[g]uard25.sh'; cat $Q/guard/MAXRUN $Q/guard/MAXHEAVY 2>/dev/null; tail -1 $Q/guard/samples.tsv
