#!/bin/bash
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
cp $S/p0_rst4.sh $S/p1_fixB.sh $Q/
bash $Q/seq27.sh p0rst4 $Q/p0_rst4.sh
CASES='T4C09 T3C03 T4C02 T4C04 T4C06' bash $Q/seq27.sh fixB $Q/p1_fixB.sh
export BIN27=$RES/bin/prims_f_r27b
for c in T3C04 T4C09 T3C03 T4C02 T4C04 T4C06; do
  bash $Q/launch27b.sh MEDIUM 400 rerun $RES/r26/runs/M26_$c B27_$c "junction_seal_flux_scale='ACOUSTIC'" "restart_write='LAST'"
done
sleep 30; echo "solvers: $(pgrep -c -f '^[^ ]*bin/prims_f')  tokens: $(ls $Q/guard/seq | wc -l)"; pgrep -af '^[^ ]*bin/prims_f' | grep -o 'runs/[A-Za-z0-9_]*' | sort -u
