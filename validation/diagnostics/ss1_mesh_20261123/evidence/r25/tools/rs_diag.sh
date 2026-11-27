#!/bin/bash
# Diagnose RSC1 DIFF: compare first rows of restart continuation vs continuous E6_LCPC
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R=$Q/runs/E6_LCPC; B=$Q/runs/RSC1
echo "== files in RSC1"; ls -la $B | head -40
for x in monitor.csv equipment.csv cranfield.csv; do
  echo "== $x RSC1 head"; head -3 $B/$x | cut -c1-200
  t0=$(sed -n 2p $B/$x | cut -d, -f1)
  echo "== $x E6 rows with col1==$t0"; awk -F, -v t="$t0" '$1==t' $R/$x | head -3 | cut -c1-200
  echo "== $x E6 grep first field"; grep -n "^$t0," $R/$x | head -3 | cut -c1-200
done
echo "== RSC1 deck diff vs E6 deck"; diff $Q/decks/RSC1.nml $Q/decks/E6_LCPC.nml
echo "== RSC1 run_status"; head -30 $B/run_status.txt
cat $Q/rerun.sh
