#!/bin/bash
# wall time vs simulated time of finished/running map and P3 runs; rate of P3S_M401 over its history
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
for d in $Q/runs/M26*_T* $Q/runs/G26X_E_N51 $Q/runs/P3T_E51_dt0*; do
  id=$(basename $d); f=$d/steps.csv; [ -f $f ] || f=$d/steps.csv.gz
  if [ -f $d/steps.csv ]; then last=$(tail -1 $d/steps.csv); else last=$(zcat $d/steps.csv.gz 2>/dev/null | tail -1); fi
  echo "$id $(echo $last | awk -F, '{printf "t=%.1f wall=%.0f s (%.1f min)", $2, $NF, $NF/60}')"
done
echo "-- P3S_M401 history"
awk -F, 'NR>1 && NR%200==0 {printf "t=%.2f wall=%.0f\n", $2, $NF}' $Q/runs/P3S_M401/steps.csv | tail -8
tail -1 $Q/runs/P3S_M401/steps.csv | awk -F, '{printf "last t=%.2f wall=%.0f\n", $2, $NF}'
head -1 $Q/runs/P3S_M401/steps.csv | cut -c1-300
grep -rn "9214\|1214" ~/Documentos/PRIMS-F-ss1-mesh-20261123/scr/*.f90 | head -8
