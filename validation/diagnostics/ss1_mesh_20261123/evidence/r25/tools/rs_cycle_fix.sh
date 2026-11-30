#!/bin/bash
# R25 P0.2 corrected comparator: every row of each restart continuation except the last one (the final step is
# shortened to land on time_dim, so it legitimately differs from the continuous run) must be byte-identical.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R=$Q/runs/E6_LCPC; W=$Q/analysis/rs_cycle
{
echo "R25 P0.2 restart through one SS1 cycle of E6_LCPC (CRANFIELD S104+S101, Euler, N51), binary prims_f_r25b"
echo "criterion: rows 1..n-1 of the continuation byte-identical to the continuous run; row n = step truncated to time_dim (excluded)"
all=1
for k in 1 2 3 4; do b=$Q/runs/RSC$k
 echo "== RSC$k $(grep -h termination_reason $b/run_status.txt) from $(grep -o "restart_step[0-9]*.dat" $Q/decks/RSC$k.nml | head -1)"
 for x in monitor.csv equipment.csv cranfield.csv conservation.csv boundary_conditions.csv front.csv riser_front.csv junction_transmission.csv global_balance.csv; do
  [ -f $b/$x ] || continue; n=$(wc -l < $b/$x); [ $n -lt 3 ] && { echo "  SKIP $x (n=$n)"; continue; }
  tail -n $((n-1)) $b/$x | head -n $((n-2)) > $W/b.csv; t0=$(sed -n 2p $b/$x | cut -d, -f1)
  awk -F, -v t="$t0" 'NR>1 && f==0 && $1==t {f=1} f' $R/$x | head -n $((n-2)) > $W/a.csv
  if cmp -s $W/a.csv $W/b.csv && [ -s $W/a.csv ]; then echo "  BITWISE $x ($((n-2)) rows)"; else echo "  DIFF $x"; all=0; fi
 done
 t1=$(sed -n 2p $b/monitor.csv | cut -d, -f1); t2=$(tail -1 $b/monitor.csv | cut -d, -f1)
 mi=$(awk -F, 'NR>1{print $5}' $b/monitor.csv | sort -g | head -1); ma=$(awk -F, 'NR>1{print $5}' $b/monitor.csv | sort -g | tail -1)
 he=$(awk -F, -v a=$t1 -v z=$t2 'NR>1 && $2+0>=a && $2+0<=z' $b/riser_head_exit.csv 2>/dev/null | wc -l)
 echo "  window $t1 .. $t2 s; P_b $mi .. $ma Pa; riser_head_exit rows in continuation: $he"
done
[ $all = 1 ] && echo "GATE P0.2-cycle PASS" || echo "GATE P0.2-cycle FAIL"
} | tee $W/summary.txt
head -3 $Q/runs/RSC1/riser_head_exit.csv
