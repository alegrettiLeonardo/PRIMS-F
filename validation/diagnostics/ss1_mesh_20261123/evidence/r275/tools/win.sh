#!/bin/bash
# R27.5 window runner: usage win.sh BINTAG LABEL "WINDOWS" ; LABEL selects the option set below (no quotes cross wsl.exe)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r275; QO=$RES/r27; mkdir -p $Q/runs $Q/decks $Q/logs
cp $RES/r273/rerun273.sh $Q/rerun275.sh; sed -i 's#Q=\$RES/r273#Q=$RES/r275#' $Q/rerun275.sh
export OMP_NUM_THREADS=1 RUNS273=$Q/runs BIN273=$RES/bin/prims_f_r275_$1 WINDOW_S=900 MIN_ADVANCE_S=0.02
lab=$2; L=$Q/logs/win.log
CT="recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE'"
GS="$V outlet_backflow='GAS_RESERVOIR' $CT restart_closure_change='REPLAY'"
P1="gas_limit_recovery='FACTORED' newton_liquid_update='ACTIVE_SET' liquid_flux_positivity='BOUND' junction_gas_reversal='MIRROR_H7R'"
B2="time_scheme='BDF2' bdf2_remap_history='RESTART' bdf2_admissibility='HISTORY'"
MU="spatial_reconstruction='MUSCL'"
IN="junction_t1_acoustic_curve='INTEGRAL'"; MX="junction_h7r_scale='MIXTURE'"
case $lab in
  HM)   O="$P1 $MX";;
  H2M)  O="$P1 $MX $B2";;
  IM)   O="$P1 $IN $MX";;
  I2M)  O="$P1 $IN $MX $B2";;
  IMM)  O="$P1 $IN $MX $MU";;
  IMP)  O="$P1 $IN $MX";;
  HP)   O="$P1";;
  *) echo "unknown label"; exit 1;;
esac
for c in $3; do
  fam=${c%%:*}; cs=${c#*:}
  if [ $fam = A ]; then src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat; add=30; else src=$RES/r26/runs/M26_$cs; rst=$QO/decks/FB_$cs.restart_source.dat; add=20; fi
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt); id=X_${cs}_$lab
  [ -f $Q/runs/$id/run_status.txt ] && continue
  a=$(df -BM /mnt/c | tail -1 | awk '{print $4}' | tr -dc 0-9); [ "$a" -ge 5500 ] || { echo "$(date +%T) STOP C: $a MB" >> $L; exit 2; }
  rm -rf $Q/runs/$id $Q/runs/$id.* $Q/decks/$id.*
  WALL=5400 bash $Q/rerun275.sh $src $id "restart_file='$rst'" "initial_u_file=''" \
    "time_dim=$(awk -v t=$t0 -v a=$add 'BEGIN{print t+a}')" "domain_monitor='WARN'" "global_balance=.true." $GS $O
  echo "$(date +%T) $id t0=$t0: $(grep -E '^status=|reached_time_s|termination_reason|junction_h7r|cpu_seconds' $Q/runs/$id/run_status.txt 2>/dev/null | tr '\n' ' ' | tr -s ' ') $(grep -o '"verdict": "[^"]*"' $Q/runs/$id/GUARD_STATUS.json 2>/dev/null)" >> $L
done
