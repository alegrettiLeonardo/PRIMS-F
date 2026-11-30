#!/bin/bash
# R27.2 P5: own runs from t = 0 (steady state of the active closure computed by the solver, initial_u_file='')
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272
export G27=$Q/guard OMP_NUM_THREADS=1 RUNS272=$Q/runs BIN272=$RES/bin/prims_f_r272b
while [ ! -f $Q/logs/rst272.DONE ]; do sleep 30; done
CT="recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE'"
for e in T3C02:900:LIQUID_RESERVOIR:SL T3C02:900:GAS_RESERVOIR:SG T4C06:600:LIQUID_RESERVOIR:SL T3C11:600:LIQUID_RESERVOIR:SL T3C12:900:LIQUID_RESERVOIR:SL T3C03:1500:LIQUID_RESERVOIR:SL; do
  IFS=: read cs tend ob tag <<< "$e"
  id=Z_${cs}_$tag
  [ -f $Q/runs/$id/run_status.txt ] && continue
  rm -rf $Q/runs/$id $Q/decks/$id.*
  extra=""
  if [ $ob = GAS_RESERVOIR ]; then extra="newton_liquid_update='EXPONENTIAL' liquid_flux_positivity='LIMITED'"; fi
  WALL=7200 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $RES/r26/runs/M26_$cs $id "initial_u_file=''" "time_dim=$tend" \
    "domain_monitor='WARN'" "global_balance=.true." "outlet_backflow='$ob'" $V $CT $extra
  echo "$(date +%T) $id: $(grep -E '^status=|reached_time_s|termination_reason|outlet_kinematic' $Q/runs/$id/run_status.txt | tr '\n' ' ' | tr -s ' ')" >> $Q/logs/p5.log
done
date > $Q/logs/p5.DONE
