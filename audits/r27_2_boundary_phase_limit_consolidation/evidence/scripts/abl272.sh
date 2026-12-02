#!/bin/bash
# R27.2 ablation on the deterministic fixtures of R27/R27.1 (restart at the last accepted state of the R26 runs).
# Closure axis: V6 (R27.1 B1984/VBHERM/down-flow rule) | V6 + SHI_PROFILE | SHI2005; outlet axis: REFUSE | GAS_RESERVOIR |
# LIQUID_RESERVOIR; junction axis: no new junction configuration this round. Control factors BRACKET + ACOUSTIC on.
# Every variant start from a BBN-generated state is a declared REPLAY (restart_closure_change='REPLAY').
# usage: abl272.sh STREAM NSTREAMS
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272; QO=$RES/r27
export BIN272=$RES/bin/prims_f_r272a G27=$Q/guard OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS272=$Q/runs
S=$1; N=$2; k=0
CT="recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V6="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984'"
SH="bendiksen_transition='STEP' drift_relation='SHI2005'"
RP="restart_closure_change='REPLAY'"
CFG=(
"C000|bendiksen_transition='LINEAR' $CT"
"C000V|$V6 $CT $RP"
"C100S|$V6 drift_gas_limit='SHI_PROFILE' $CT $RP"
"C100H|$SH $CT $RP"
"C010L|$V6 outlet_backflow='LIQUID_RESERVOIR' $CT $RP"
"C110S|$V6 drift_gas_limit='SHI_PROFILE' outlet_backflow='GAS_RESERVOIR' $CT $RP"
"C110H|$SH outlet_backflow='GAS_RESERVOIR' $CT $RP"
"C110SL|$V6 drift_gas_limit='SHI_PROFILE' outlet_backflow='LIQUID_RESERVOIR' $CT $RP"
)
for c in B:T4C06 A:T4C01 A:T4C05 A:T3C05 A:T3C08 B:T3C04 B:T4C09 B:T3C03 A:T3C11 A:T3C12 A:T3C06; do
  fam=${c%%:*}; cs=${c#*:}
  if [ $fam = A ]; then src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat; add=30; else src=$RES/r26/runs/M26_$cs; rst=$QO/decks/FB_$cs.restart_source.dat; add=20; fi
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt)
  for e in "${CFG[@]}"; do
    tag=${e%%|*}; opts=${e#*|}; k=$((k+1))
    [ $((k % N)) = $((S % N)) ] || continue
    id=X_${cs}_$tag
    [ -f $Q/runs/$id/run_status.txt ] && continue
    rm -rf $Q/runs/$id $Q/decks/$id.*
    WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $src $id "restart_file='$rst'" "initial_u_file=''" \
      "time_dim=$(awk -v t=$t0 -v a=$add 'BEGIN{print t+a}')" "domain_monitor='WARN'" "global_balance=.true." $opts
    echo "$(date +%H:%M:%S) $id t0=$t0: $(grep -E '^status=|reached_time_s|termination_reason|outlet_kinematic|restart_closure' $Q/runs/$id/run_status.txt 2>/dev/null | tr '\n' ' ' | sed 's/  */ /g') $(tail -1 $Q/logs/$id.log 2>/dev/null | cut -c1-80)" >> $Q/logs/abl272.log
  done
done
date > $Q/logs/abl272_$S.DONE
