#!/bin/bash
# R27.1 P5: top boundary - RESERVOIR backflow state on the ONLY fixture that ends at the outlet with 3132 (T4C06), per closure variant.
# Runs after abl2.sh (same slot budget). Control without RESERVOIR: AB_T4C06_<tag> of abl.sh.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r271; QO=$RES/r27
export BIN271=$RES/bin/prims_f_r271b G27=$Q/guard OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS271=$Q/runs
while [ ! -f $Q/logs/abl2.DONE ]; do sleep 30; done
CFG=(
"R27|bendiksen_transition='LINEAR' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
"V4|bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='SMOOTH' bendiksen_downflow='B1984' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
"V5|bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
)
for cs in T4C06; do
  src=$RES/r26/runs/M26_$cs; rst=$QO/decks/FB_$cs.restart_source.dat; add=20
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt)
  for e in "${CFG[@]}"; do tag=${e%%|*}; opts=${e#*|}
    for ar in 0.50 0.80 0.95; do
      id=TB_${cs}_${tag}_R${ar/./}
      [ -f $Q/runs/$id/run_status.txt ] && continue
      rm -rf $Q/runs/$id $Q/decks/$id.*
      WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $id "restart_file='$rst'" "initial_u_file=''" \
        "time_dim=$(awk -v t=$t0 -v a=$add 'BEGIN{print t+a}')" "domain_monitor='WARN'" "outlet_backflow='RESERVOIR'" "outlet_reservoir_alpha=$ar" $opts
      echo "$(date +%H:%M:%S) $id t0=$t0: $(grep -E '^status=|reached_time_s|termination_reason|last_rejection_status|outlet_reservoir_evaluations' $Q/runs/$id/run_status.txt 2>/dev/null | tr '\n' ' ' | sed 's/  */ /g')" >> $Q/logs/abl3.log
    done
  done
done
date > $Q/logs/abl3.DONE
