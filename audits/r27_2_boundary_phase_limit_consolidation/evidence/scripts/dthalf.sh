#!/bin/bash
# R27.2 P4.2: temporal discretization error of the R27.1 variant windows (release binary r271b, dt_max halved)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272; R1=$RES/r271/runs
export G27=$Q/guard OMP_NUM_THREADS=1 RUNS272=$Q/runs BIN272=$RES/bin/prims_f_r271b
for p in T4C05_V4 T4C01_V5 T3C11_V1; do
  id=H_${p}; [ -f $Q/runs/$id/run_status.txt ] && continue; rm -rf $Q/runs/$id $Q/decks/$id.*
  # the r271 deck of VQ_*_C lives in r271/decks: rerun272 derives the deck path from the source run directory
  WALL=1800 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $R1/VQ_${p}_C $id "dt_max_s=0.03125"
done
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r272
for p in T4C05_V4 T4C01_V5 T3C11_V1; do
  echo "=== $p  release vs debug"; python3 $S/dr2.py $R1/VQ_${p}_C $R1/VQ_${p}_DBG 2>&1 | sed -n 2p
  echo "    release vs release dt/2"; python3 $S/dr2.py $R1/VQ_${p}_C $Q/runs/H_${p} 2>&1 | sed -n 2p
done > $Q/logs/dthalf.log
date > $Q/logs/dthalf.DONE
