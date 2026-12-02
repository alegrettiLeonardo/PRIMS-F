#!/bin/bash
# R27.5 queue (sequential): T3C02 from t = 0 with INTEGRAL, then the eleven windows (GFH + INTEGRAL = label GFI)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r275; QO=$RES/r27; mkdir -p $Q/runs $Q/decks $Q/logs
cp $RES/r273/rerun273.sh $Q/rerun275.sh; sed -i 's#Q=\$RES/r273#Q=$RES/r275#' $Q/rerun275.sh
export OMP_NUM_THREADS=1 RUNS273=$Q/runs BIN273=$RES/bin/prims_f_r275_${BINTAG:-c}
L=$Q/logs/q275.log
CT="recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE'"
N="gas_limit_recovery='FACTORED' newton_liquid_update='ACTIVE_SET' liquid_flux_positivity='BOUND' junction_gas_reversal='MIRROR_H7R' junction_t1_acoustic_curve='INTEGRAL'"
chk() { a=$(df -BM /mnt/c | tail -1 | awk '{print $4}' | tr -dc 0-9); [ "$a" -ge 5500 ] || { echo "$(date +%T) STOP C: $a MB" >> $L; exit 2; }; }
if [ "${SKIP_T3C02:-0}" != 1 ]; then
  chk; id=Z_T3C02_I; rm -rf $Q/runs/$id $Q/runs/$id.* $Q/decks/$id.*
  WINDOW_S=3600 MIN_ADVANCE_S=1e-5 WALL=21600 bash $Q/rerun275.sh $RES/r26/runs/M26_T3C02 $id "initial_u_file=''" "time_dim=900" \
    "domain_monitor='WARN'" "global_balance=.true." "outlet_backflow='GAS_RESERVOIR'" $V $CT $N
  echo "$(date +%T) $id: $(grep -E '^status=|reached_time_s|termination_reason|seal_events|unseal_events|acoustic_integral|cpu_seconds' $Q/runs/$id/run_status.txt | tr '\n' ' ' | tr -s ' ')" >> $L
fi
GS="$V outlet_backflow='GAS_RESERVOIR' $CT restart_closure_change='REPLAY'"
for c in ${WINS:-B:T4C06 A:T4C01 A:T4C05 A:T3C05 A:T3C08 B:T3C04 B:T4C09 B:T3C03 A:T3C11 A:T3C12 A:T3C06}; do
  fam=${c%%:*}; cs=${c#*:}
  if [ $fam = A ]; then src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat; add=30; else src=$RES/r26/runs/M26_$cs; rst=$QO/decks/FB_$cs.restart_source.dat; add=20; fi
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt); id=X_${cs}_${LABEL:-GFI}
  [ -f $Q/runs/$id/run_status.txt ] && continue
  chk; rm -rf $Q/runs/$id $Q/runs/$id.* $Q/decks/$id.*
  WINDOW_S=900 MIN_ADVANCE_S=0.02 WALL=5400 bash $Q/rerun275.sh $src $id "restart_file='$rst'" "initial_u_file=''" \
    "time_dim=$(awk -v t=$t0 -v a=$add 'BEGIN{print t+a}')" "domain_monitor='WARN'" "global_balance=.true." $GS $N ${EXTRA:-}
  echo "$(date +%T) $id t0=$t0: $(grep -E '^status=|reached_time_s|termination_reason|junction_h7r|acoustic_integral|cpu_seconds' $Q/runs/$id/run_status.txt 2>/dev/null | tr '\n' ' ' | tr -s ' ') $(grep -o '"verdict": "[^"]*"' $Q/runs/$id/GUARD_STATUS.json 2>/dev/null)" >> $L
done
date > $Q/logs/q275_${LABEL:-GFI}.DONE
