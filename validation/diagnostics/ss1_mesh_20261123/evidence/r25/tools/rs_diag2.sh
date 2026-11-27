#!/bin/bash
# Find first differing row between restart continuation and continuous E6_LCPC, per file and per RSC run
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R=$Q/runs/E6_LCPC; W=$Q/analysis/rs_cycle
for k in 1 2 3 4; do b=$Q/runs/RSC$k
 for x in monitor.csv equipment.csv cranfield.csv conservation.csv boundary_conditions.csv front.csv; do
  [ -f $b/$x ] || continue; n=$(wc -l < $b/$x); tail -n $((n-1)) $b/$x > $W/b.csv; t0=$(sed -n 2p $b/$x | cut -d, -f1)
  awk -F, -v t="$t0" 'NR>1 && f==0 && $1==t {f=1} f' $R/$x | head -n $((n-1)) > $W/a.csv
  na=$(wc -l < $W/a.csv); nb=$(wc -l < $W/b.csv)
  fd=$(cmp $W/a.csv $W/b.csv 2>&1 | head -1)
  ln=$(diff <(cat $W/a.csv) <(cat $W/b.csv) | head -1)
  # count identical leading lines
  same=$(paste -d'\n' $W/a.csv $W/b.csv | awk 'NR%2==1{a=$0;next} {if(a==$0)c++; else {print c; exit}} END{if(c==NR/2)print c" (all)"}' | head -1)
  echo "RSC$k $x rowsA=$na rowsB=$nb identical_leading_rows=$same first_diff=[$ln]"
 done
 echo "-- last 2 rows RSC$k monitor"; tail -2 $b/monitor.csv | cut -c1-120
done
