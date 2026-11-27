#!/bin/bash
# R25 P0.2: CRANFIELD restart through a whole SS1 cycle (blowdown, head exit remap): resume E6_LCPC from 4 consecutive
# restart files (20 s apart, one cycle ~73 s) for 40 s each; compare with the continuous run, bit for bit.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R=$Q/runs/E6_LCPC; W=$Q/analysis/rs_cycle; mkdir -p $W
export BIN25=$RES/bin/prims_f_r25b
files=$(ls $R/restart_step*.dat | sort -V | sed -n '12,15p')
k=0
for f in $files; do k=$((k+1))
  st=$(basename $f .dat | tr -dc 0-9); t=$(awk -F, -v s=$((st+1)) '$1==s {print $2; exit}' $R/equipment.csv)
  te=$(python3 -c "print(round(float('$t')+40.0,3))")
  echo "RS$k: $(basename $f) (accepted step $st, next row t=$t) -> time_dim $te"
  bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $R RSC$k "restart_file='$f'" "initial_u_file=''" time_dim=$te &
  sleep 20
done
wait
for k in 1 2 3 4; do b=$Q/runs/RSC$k; echo "== RSC$k $(grep -h termination_reason $b/run_status.txt)"
  ok=1; for x in monitor.csv equipment.csv cranfield.csv conservation.csv boundary_conditions.csv front.csv; do
    [ -f $b/$x ] || continue; n=$(wc -l < $b/$x); tail -n $((n-1)) $b/$x > $W/b.csv; t0=$(sed -n 2p $b/$x | cut -d, -f1)
    awk -F, -v t="$t0" 'NR>1 && f==0 && $1==t {f=1} f' $R/$x | head -n $((n-1)) > $W/a.csv
    cmp -s $W/a.csv $W/b.csv && echo "  BITWISE $x ($((n-1)) rows)" || { echo "  DIFF $x"; ok=0; }
  done
  mi=$(awk -F, 'NR>1{print $5}' $b/monitor.csv | sort -g | head -1); ma=$(awk -F, 'NR>1{print $5}' $b/monitor.csv | sort -g | tail -1)
  echo "  P_b range over the continuation: $mi .. $ma Pa; head exits in window: $(grep -c . $b/front.csv 2>/dev/null)"
done | tee $W/summary.txt
