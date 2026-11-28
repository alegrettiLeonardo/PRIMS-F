#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $S/r26_map_fig.py $A/
cd $A && python3 r26_map_fig.py $A $Q/linmap $A/map_pilot.png $A/map_pilot.json 2>&1 | grep -v Warning | tail -3
cp $A/map_pilot.png $S/map_pilot_preview.png
