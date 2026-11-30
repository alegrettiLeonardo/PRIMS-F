#!/bin/bash
# R27.2 P5 (parallel part): one background job per remaining case; each goes through the semaphore (max 4 runs)
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272
for p in $(pgrep -f "r272/p5.sh"); do kill $p; done
CT="recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE'"
one() {
  cs=$1; tend=$2; id=Z_${cs}_SL
  [ -f $Q/runs/$id/run_status.txt ] && return
  rm -rf $Q/runs/$id $Q/decks/$id.*
  G27=$Q/guard OMP_NUM_THREADS=1 RUNS272=$Q/runs BIN272=$RES/bin/prims_f_r272b WALL=7200 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $RES/r26/runs/M26_$cs $id "initial_u_file=''" "time_dim=$tend" \
    "domain_monitor='WARN'" "global_balance=.true." "outlet_backflow='LIQUID_RESERVOIR'" $V $CT
  echo "$(date +%T) $id: $(grep -E '^status=|reached_time_s|termination_reason|outlet_kinematic' $Q/runs/$id/run_status.txt | tr '\n' ' ' | tr -s ' ')" >> $Q/logs/p5.log
  date > $Q/logs/p5_$cs.DONE
}
export -f one; export Q RES CT V
for e in T4C06:600 T3C11:600 T3C12:900 T3C03:1500; do
  cs=${e%%:*}; te=${e#*:}
  setsid nohup bash -c "one $cs $te" > $Q/logs/p5_$cs.out 2>&1 < /dev/null &
  sleep 2
done
sleep 3; pgrep -af "bash -c one" | cut -c1-60; pgrep -af "r272/p5.sh" | wc -l
