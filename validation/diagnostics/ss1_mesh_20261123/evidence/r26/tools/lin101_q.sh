#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; L=$Q/linmap
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $S/lin_map3.sh $Q/lin_map3.sh
grep -E '^L_(G_jg1.0_jl0.7|G_jg1.0_jl1.0|G_jg2.0_jl0.4|G_jg2.0_jl0.7|G_jg0.1_jl0.7|G_jg0.1_jl1.0|T3C20|T4C15) ' $L/points.txt | sed 's/^L_/L101_/' > $L/points_n101.txt
cat $L/points_n101.txt
setsid nohup bash $Q/lin_map3.sh > $Q/logs/lin_map3.log 2>&1 < /dev/null &
sleep 3; pgrep -af '[l]in_map3' | head -2
