#!/bin/bash
# R27.4 quick bitwise regression of a binary (no concurrency guard; one run at a time):
#  legacy: default SS1 reference 60 s and an R27.1 variant fixture (vs R27.1 runs), R27.2 liquid-reservoir window and LQ
#  window (vs R27.2 runs); R27.3: the GFR window T4C06 (MIRROR_SLUG, vs r273 X_T4C06_GFR) and T3C02 GFR 60 s prefix
#  is not available, so the GFR T4C01 window (reverse solutions used) is compared too.
# usage: qreg274.sh BINTAG
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r275; O=$Q/logs/qreg_$1.log
cp $RES/r273/rerun273.sh $Q/rerun275.sh; sed -i 's#Q=\$RES/r273#Q=$RES/r275#' $Q/rerun275.sh
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS273=$Q/runs BIN273=$RES/bin/prims_f_r275_$1 WINDOW_S=2400 MIN_ADVANCE_S=1e-5
: > $O
for pair in "r271/runs/R7q_STEP:QR_$1_STEP60" "r271/runs/AB_T3C11_R27:QR_$1_R27" "r272/runs/X_T4C06_C110SL:QR_$1_C110SL" \
            "r272/runs/Y_T4C05_C110S_LQ:QR_$1_LQ" "r273/runs/X_T4C06_GFR:QR_$1_GFR_T4C06" "r273/runs/X_T4C01_GFR:QR_$1_GFR_T4C01" "r274/runs/X_T3C05_GFH:QR_$1_GFH_T3C05" "r274/runs/Z_T3C02_H:QR_$1_T3C02_H"; do
  src=$RES/${pair%%:*}; id=${pair#*:}
  a=$(df -BM /mnt/c | tail -1 | awk '{print $4}' | tr -dc 0-9)
  if [ "$a" -lt 5500 ]; then echo "STOP: C: avail ${a} MB" >> $O; exit 2; fi
  rm -rf $Q/runs/$id $Q/runs/$id.* $Q/decks/$id.*
  WALL=4000 bash $Q/rerun275.sh $src $id
  bad=""; for f in monitor.csv fields.csv conservation.csv junction_transmission.csv boundary_conditions.csv momentum_ledger.csv checkpoint.dat rejected_proposals.csv domain_events.csv front.csv; do
    [ -f $src/$f ] || continue; cmp -s $src/$f $Q/runs/$id/$f || bad="$bad $f"; done
  a=$(grep -v -E "seconds|cpu|wall|junction_h7r|junction_h4" $src/run_status.txt | sha256sum); b=$(grep -v -E "seconds|cpu|wall|junction_h7r|junction_h4" $Q/runs/$id/run_status.txt | sha256sum)
  [ "$a" = "$b" ] || bad="$bad run_status(non-timing)"
  echo "$(date +%T) $id vs ${pair%%:*}: $([ -z "$bad" ] && echo IDENTICAL || echo "DIFFERS:$bad") [$(grep -E '^status=|reached_time_s' $Q/runs/$id/run_status.txt | tr '\n' ' ' | tr -s ' ')]" >> $O
done
date > $Q/logs/qreg_$1.DONE
