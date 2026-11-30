#!/bin/bash
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; P=$RES/r18/runs/P18D_LIM; N=$Q/fruns/R7w_LIM18
ls $P | head -30 | tr '\n' ' '; echo
ls $N | head -30 | tr '\n' ' '; echo
m=$(tail -1 $N/monitor.csv | cut -d, -f1 | awk '{print $1-0.2}'); echo "window t <= $m"
for f in monitor.csv front.csv gas_flux_limiter.csv junction_transmission.csv; do
  [ -f $P/$f ] || { echo "$f: missing in reference"; continue; }
  k=$(head -1 $P/$f | tr ',' '\n' | grep -n -x 'time_s' | cut -d: -f1); [ -z "$k" ] && k=1
  na=$(awk -F, -v m=$m -v k=$k 'NR>1&&$k+0<=m' $P/$f | wc -l); nb=$(awk -F, -v m=$m -v k=$k 'NR>1&&$k+0<=m' $N/$f | wc -l)
  a=$(awk -F, -v m=$m -v k=$k 'NR>1&&$k+0<=m' $P/$f | sha256sum | cut -c1-12); b=$(awk -F, -v m=$m -v k=$k 'NR>1&&$k+0<=m' $N/$f | sha256sum | cut -c1-12)
  echo "$f rows $na/$nb sha $a/$b $([ "$a" = "$b" ] && echo IDENTICAL || echo DIFF)"
done
