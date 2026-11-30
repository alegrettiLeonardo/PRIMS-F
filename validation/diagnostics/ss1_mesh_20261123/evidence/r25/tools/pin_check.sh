#!/bin/bash
# inlet pressure at the R23 restart state (t ~ 414 s) and over the E6 cycle window
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25
m=$RES/r23/runs/BCREF_E_N51/monitor.csv
echo "R23 BCREF_E_N51 p_in near 414 s:"; awk -F, 'NR>1 && $1+0>413.5 && $1+0<414.5 {print $1, $3}' $m | tail -3
echo "E6 p_in min/max 600-1014 s:"; awk -F, 'NR>1 && $1+0>=600 {print $3}' $Q/runs/E6_LCPC/monitor.csv | sort -g | sed -n '1p;$p'
echo "E6 first rows p_in:"; awk -F, 'NR>1 && NR<6 {print $1,$3}' $Q/runs/E6_LCPC/monitor.csv
echo "E6 p_in rate max (Pa/s) 600-1014:"; awk -F, 'NR>1 && $1+0>=600 {if(t!=""){r=($3-p)/($1-t); if(r>mx)mx=r; if(r<mn)mn=r}; t=$1;p=$3} END{print mn, mx}' $Q/runs/E6_LCPC/monitor.csv
grep -h -E 'gas_feed|feed_' $RES/r24/decks/*.nml | sort | uniq -c | sort -rn | head -12
ls $RES/r24/runs | grep -i -E 'feed|vol|valve' | head
