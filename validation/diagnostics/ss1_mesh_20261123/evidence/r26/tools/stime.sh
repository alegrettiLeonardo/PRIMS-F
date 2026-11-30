#!/bin/bash
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $S/r26_spacetime.py $A/; mkdir -p $A/fig $A/trim
cd $A && nice python3 r26_spacetime.py $A/fig/spacetime_r26.png $A/trim 2 \
  "caso 2 SS1 N201=$Q/runs/P3T_M201_dt03" "T4C10 SS1=$Q/runs/M26_T4C10" "T3C18 SS2=$Q/runs/M26_T3C18" 2>&1 | grep -v Warn
cp $A/fig/spacetime_r26.png $S/spacetime_preview.png; du -sh $A/trim/*
