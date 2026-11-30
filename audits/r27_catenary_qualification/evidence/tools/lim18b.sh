#!/bin/bash
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; P=$RES/r18/runs/P18D_LIM/junction_transmission.csv; N=$RES/r27/fruns/R7w_LIM18/junction_transmission.csv
n=$(($(wc -l < $N)-1)); echo "new rows $n"
diff <(sed -n "2,$((n+1))p" $P) <(sed -n "2,$((n+1))p" $N) | head -6 | cut -c1-200
echo "rows differing (first $n): $(diff <(sed -n "2,$((n+1))p" $P) <(sed -n "2,$((n+1))p" $N) | grep -c '^<')"
echo "same after dropping column 7 (F3*) of failed records (face_status != 0):"
cmp <(sed -n "2,$((n+1))p" $P | awk -F, 'BEGIN{OFS=","} $10+0!=0{$7="X"}1') <(sed -n "2,$((n+1))p" $N | awk -F, 'BEGIN{OFS=","} $10+0!=0{$7="X"}1') && echo IDENTICAL
