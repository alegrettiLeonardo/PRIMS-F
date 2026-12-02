#!/bin/bash
# R27.2 quick bitwise regression of a binary against R27.1 runs (default SS1 reference 60 s and two R27.1 variant fixtures)
# usage: qreg.sh BINTAG
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272; O=$Q/logs/qreg_$1.log
export G27=$Q/guard OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS272=$Q/runs BIN272=$RES/bin/prims_f_r272_$1
: > $O
for pair in "runs/R7q_STEP:QR_$1_STEP60" "runs/AB_T3C11_R27:QR_$1_R27"; do
  src=$RES/r271/${pair%%:*}; id=${pair#*:}
  rm -rf $Q/runs/$id $Q/decks/$id.*
  WALL=1800 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $src $id
  bad=""; for f in monitor.csv fields.csv conservation.csv junction_transmission.csv boundary_conditions.csv momentum_ledger.csv checkpoint.dat rejected_proposals.csv domain_events.csv; do
    [ -f $src/$f ] || continue; cmp -s $src/$f $Q/runs/$id/$f || bad="$bad $f"; done
  a=$(grep -v -E "seconds|cpu|wall" $src/run_status.txt | sha256sum); b=$(grep -v -E "seconds|cpu|wall" $Q/runs/$id/run_status.txt | sha256sum)
  [ "$a" = "$b" ] || bad="$bad run_status(non-timing)"
  echo "$(date +%T) $id vs ${pair%%:*}: $([ -z "$bad" ] && echo IDENTICAL || echo "DIFFERS:$bad") [$(grep -E '^status=|reached_time_s' $Q/runs/$id/run_status.txt | tr '\n' ' ' | tr -s ' ')]" >> $O
done
date > $Q/logs/qreg_$1.DONE
