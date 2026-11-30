#!/bin/bash
# R27.2: evanescent-liquid options (dev10) on the gas-reservoir configuration C110S of four fixtures
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272
export G27=$Q/guard OMP_NUM_THREADS=1 RUNS272=$Q/runs BIN272=$RES/bin/prims_f_r272_dev10
for cs in T4C01 T4C05 T3C05 T3C08; do
  id=Y_${cs}_C110S_LQ; [ -f $Q/runs/$id/run_status.txt ] && continue; rm -rf $Q/runs/$id $Q/decks/$id.*
  WALL=1800 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $Q/runs/X_${cs}_C110S $id "newton_liquid_update='EXPONENTIAL'" "liquid_flux_positivity='LIMITED'"
  echo "$(date +%T) $id: $(grep -E '^status=|reached_time_s|termination_reason|outlet_kinematic|liquid_flux_limited' $Q/runs/$id/run_status.txt | tr '\n' ' ' | tr -s ' ')" >> $Q/logs/liq4.log
done
date > $Q/logs/liq4.DONE
