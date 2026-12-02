#!/bin/bash
# R27.6 bitwise regression of a binary against the historical references (one run at a time, supervised).
# usage: qreg276.sh BIN TAG [PAIR ...]     PAIR = src_run_dir_relative_to_RES:NEW_ID (default: the eight R27.5 pairs)
# Data files must be identical (cmp); run_status.txt may differ only in timing lines and in the diagnostics
# added after the reference was produced (listed in NEWDIAG).
exec < /dev/null
. $(dirname $0)/env276.sh
export BIN=$1; tag=$2; shift 2; O=$Q/logs/qreg_$tag.log
NEWDIAG='seconds|cpu|wall|junction_h7r|junction_h4|reverse_face_jacobian_onesided|junction_g0_decisions|junction_face_solves|junction_face_cpu|acoustic_integral'
pairs=${*:-"r271/runs/R7q_STEP:QR_${tag}_STEP60 r271/runs/AB_T3C11_R27:QR_${tag}_R27 r272/runs/X_T4C06_C110SL:QR_${tag}_C110SL r272/runs/Y_T4C05_C110S_LQ:QR_${tag}_LQ r273/runs/X_T4C06_GFR:QR_${tag}_GFR_T4C06 r273/runs/X_T4C01_GFR:QR_${tag}_GFR_T4C01 r274/runs/X_T3C05_GFH:QR_${tag}_GFH_T3C05 r274/runs/Z_T3C02_H:QR_${tag}_T3C02_H"}
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $O
for pair in $pairs; do
  src=$RES/${pair%%:*}; id=${pair#*:}
  [ -f $Q/runs/$id/run_status.txt ] && continue
  wait_launch || { echo "$(date +%T) $id: launch refused: $(may_launch)" >> $O; exit 2; }
  rm -rf $Q/runs/$id $Q/runs/$id.* $Q/decks/$id.*
  WALL=${WALL:-6000} WINDOW_S=2400 MIN_ADVANCE_S=1e-5 bash $T/rerun276.sh $src $id
  bad=""; for f in monitor.csv fields.csv conservation.csv junction_transmission.csv boundary_conditions.csv momentum_ledger.csv \
      checkpoint.dat rejected_proposals.csv domain_events.csv front.csv riser_front.csv global_balance.csv restart.dat; do
    [ -f $src/$f ] || continue; cmp -s $src/$f $Q/runs/$id/$f || bad="$bad $f"; done
  # steps.csv: all columns except CPU/wall (13-15)
  if [ -f $src/steps.csv ]; then cmp -s <(cut -d, -f1-12 $src/steps.csv) <(cut -d, -f1-12 $Q/runs/$id/steps.csv) || bad="$bad steps.csv(cols1-12)"; fi
  a=$(grep -v -E "$NEWDIAG" $src/run_status.txt | sha256sum); b=$(grep -v -E "$NEWDIAG" $Q/runs/$id/run_status.txt | sha256sum)
  [ "$a" = "$b" ] || bad="$bad run_status(non-timing)"
  echo "$(date +%T) $id vs ${pair%%:*}: $([ -z "$bad" ] && echo IDENTICAL || echo "DIFFERS:$bad") [$(grep -E '^status=|reached_time_s' $Q/runs/$id/run_status.txt | tr '\n' ' ' | tr -s ' ')]" >> $O
done
date > $Q/logs/qreg_$tag.DONE
