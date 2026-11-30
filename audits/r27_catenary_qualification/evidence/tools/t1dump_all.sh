#!/bin/bash
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
P=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/p1
for f in $P/t1fail_*_1.txt $P/t1fail_T4C04_1.txt; do
  echo "######## $(basename $f)"
  prlimit --as=3221225472 -- python3 $S/t1dump_an.py $f | grep -E '^(status|x |y |rr|sc2|sv|it |---|    min|    r1>0)' | sed 's/  */ /g' | cut -c1-200
done
