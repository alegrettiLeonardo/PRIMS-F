#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $S/r26_nltab.py $S/r26_failcause.py $A/
L=""; for d in $(ls -d $Q/runs/M26*_T* | grep -v '_R$') $A/stitched/M26*_T*; do [ -f $d/run_status.txt ] || continue; grep -q 'termination_reason=COMPLETED' $d/run_status.txt && continue; L="$L $d"; done
cd $A && nice python3 r26_failcause.py $A/fail_causes.json $L > $A/fail_causes.txt 2>&1
python3 r26_nltab.py $A $A/nl_table.md $A/nl_table.json
cp $A/nl_table.md $S/nl_table.md
