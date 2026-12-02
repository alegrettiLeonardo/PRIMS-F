#!/bin/bash
# R27_T3C02 (stopped by the guard at ~912 s) vs R26 M26_T3C02 over the common window, row by row (read-only)
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; A=$RES/r26/runs/M26_T3C02; B=$RES/r27/runs/R27_T3C02
cat_() { [ -f $1 ] && cat $1 || zcat $1.gz; }
nb=$(($(cat_ $B/monitor.csv | wc -l)-1)); m=$(cat_ $B/monitor.csv | tail -1 | cut -d, -f1 | awk '{print $1+0}')
echo "R27_T3C02 monitor rows $nb, last t $m s (run stopped by the 13:29 preventive stop)"
for f in monitor.csv conservation.csv junction_transmission.csv front.csv riser_front.csv; do
  [ -e $B/$f ] || [ -e $B/$f.gz ] || { echo "$f: absent"; continue; }
  n=$(($(cat_ $B/$f | wc -l)-2)); [ $n -lt 1 ] && continue
  a=$(cat_ $A/$f | sed -n "2,$((n+1))p" | sha256sum | cut -c1-12); b=$(cat_ $B/$f | sed -n "2,$((n+1))p" | sha256sum | cut -c1-12)
  echo "$f: first $n rows R26 $a / R27 $b $([ "$a" = "$b" ] && echo IDENTICAL || echo DIFF)"
done
# cycle metrics of the window with the frozen classifier on a copy (run_status of R26 marks completion; the window is classified as data)
