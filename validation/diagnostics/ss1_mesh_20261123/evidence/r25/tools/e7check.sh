#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25/runs
for f in monitor.csv cranfield.csv conservation.csv; do cmp -s $Q/E6_LCPC/$f $Q/E7_FULL/$f && echo "E7 == E6 $f bitwise" || { echo "E7 != E6 $f"; cmp $Q/E6_LCPC/$f $Q/E7_FULL/$f | head -1; }; done
echo "E7 feed columns (p_feed, M_feed, mg_feed_to_pipe, mg_supply) min/max:"
awk -F, 'NR>1 && $2+0>=600 {for(i=12;i<=15;i++){if(NR==2||mn[i]==""||$i+0<mn[i])mn[i]=$i+0; if(mx[i]==""||$i+0>mx[i])mx[i]=$i+0}} END{for(i=12;i<=15;i++)print i, mn[i], mx[i]}' $Q/E7_FULL/equipment.csv
grep -h -E 'equipment=|feed_final|equipment_valve' $Q/E7_FULL/run_status.txt
echo "S6_GL50 / E7c progress:"; for r in S6_GL50 E7c_METER10; do tr -d '\0' < $Q/$r.stdout | grep -a 't(s)=' | tail -1 | cut -c1-60; done
