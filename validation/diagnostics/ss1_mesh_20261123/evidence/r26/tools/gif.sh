#!/bin/bash
# PyVista animations (1-D cell values on the reconstructed catenary centreline) for 2 cycles of SS1 (T4C10) and SS2 (T3C18)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
D=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123
cd $A && nice python3 r26_spacetime.py $A/fig/spacetime_r26.png $A/trim 2 \
  "caso 2 SS1 N201=$Q/runs/P3T_M201_dt03" "T4C10 SS1=$Q/runs/M26_T4C10" "T3C18 SS2=$Q/runs/M26_T3C18" > /dev/null 2>&1
mkdir -p $A/anim
export PYVISTA_OFF_SCREEN=true
timeout 1800 nice python3 $D/plot_temporal_pyvista.py $A/anim --anim T4C10_SS1=$A/trim/M26_T4C10_trim T3C18_SS2=$A/trim/M26_T3C18_trim --var alpha \
   --title 'R26: T4C10 (SS1) e T3C18 (SS2), BBN 2010 Tabelas 3/4, Euler/Roe N51' 2>&1 | grep -v Warn | tail -15
ls -la $A/anim | awk '{print $5, $9}' | sort -k2 | head -30; du -sh $A/anim
