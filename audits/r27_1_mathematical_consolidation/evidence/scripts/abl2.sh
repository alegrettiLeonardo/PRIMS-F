#!/bin/bash
# R27.1 P5: top boundary - RESERVOIR backflow state on the fixtures that end at the outlet, per closure variant
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r271; QO=$RES/r27
export BIN271=$RES/bin/prims_f_r271b G27=$Q/guard OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS271=$Q/runs
CFG=(
"R27|bendiksen_transition='LINEAR' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
"V4|bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='SMOOTH' bendiksen_downflow='B1984' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
)
for c in A:T3C11 A:T3C12 B:T3C03; do
  fam=${c%%:*}; cs=${c#*:}
  if [ $fam = A ]; then src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat; add=30; else src=$RES/r26/runs/M26_$cs; rst=$QO/decks/FB_$cs.restart_source.dat; add=20; fi
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt)
  for e in "${CFG[@]}"; do tag=${e%%|*}; opts=${e#*|}
    for ar in 0.50 0.80 0.95; do
      id=TB_${cs}_${tag}_R${ar/./}
      [ -f $Q/runs/$id/run_status.txt ] && continue
      rm -rf $Q/runs/$id $Q/decks/$id.*
      WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $id "restart_file='$rst'" "initial_u_file=''" \
        "time_dim=$(awk -v t=$t0 -v a=$add 'BEGIN{print t+a}')" "domain_monitor='WARN'" "outlet_backflow='RESERVOIR'" "outlet_reservoir_alpha=$ar" $opts
      echo "$(date +%H:%M:%S) $id t0=$t0: $(grep -E '^status=|reached_time_s|termination_reason|last_rejection_status' $Q/runs/$id/run_status.txt 2>/dev/null | tr '\n' ' ' | sed 's/  */ /g') $(tail -1 $Q/logs/$id.log | cut -c1-80)" >> $Q/logs/abl2.log
    done
  done
done
date > $Q/logs/abl2.DONE
