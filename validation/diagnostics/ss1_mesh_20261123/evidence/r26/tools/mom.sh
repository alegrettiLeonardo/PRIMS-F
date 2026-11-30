#!/bin/bash
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $S/r26_momentum_audit.py $A/; mkdir -p $A/fig
cd $A && nice python3 r26_momentum_audit.py $A/momentum_audit.json $A/fig/momentum_audit.png 3 \
  "caso 2 SS1 (BDF2/MUSCL N201)=$Q/runs/P3T_M201_dt03" "T4C10 SS1 (Euler/Roe N51)=$Q/runs/M26_T4C10" "T3C18 SS2 (Euler/Roe N51)=$Q/runs/M26_T3C18" 2>&1 | grep -v Warn
cp $A/fig/momentum_audit.png $S/momentum_audit_preview.png
