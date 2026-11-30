#!/bin/bash
# R24 P2.5 with the binary r24b: restart bitwise (BE, BDF2) and Jacobian audit at 436 s; then the equipment DOE.
exec < /dev/null
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r24
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R3=$RES/r23/runs; T=b
export BIN24=$RES/bin/prims_f_r24b
SEP="\"separator_model='DYNAMIC'\" separator_volume_m3=0.5 separator_liquid_m3=0.25 separator_level_tau_s=20.0"
FEED="\"gas_feed_model='VALVE'\" feed_pressure_Pa=4.0e5"
A=$Q/analysis/jac_audit; W=$Q/analysis/tmp; mkdir -p $A $W
eval bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/DOE_C1_CONST ${T}RS_BE time_dim=440.0 checkpoint_interval_s=5.0 $SEP $FEED &
sleep 40
eval bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/T2_F_dt0.0625 ${T}RS_F time_dim=830.0 "\"restart_file='$R3/T2_F_dt0.0625/restart.dat'\"" "\"initial_u_file=''\"" "\"restart_write='ALL'\"" checkpoint_interval_s=5.0 $SEP $FEED &
wait
for r in ${T}RS_BE ${T}RS_F; do
  f=$(ls $Q/runs/$r/restart_step*.dat | sort -V | sed -n 3p); echo "restart from $f"
  eval bash $Q/jobs/slot.sh bash $Q/rerun.sh $Q/runs/$r ${r}2 "\"restart_file='$f'\"" "\"initial_u_file=''\"" &
  sleep 40
done
wait
for c in SEP BOTH; do
  case $c in SEP) O="$SEP";; BOTH) O="$SEP $FEED";; esac
  ( export PRIMS_JAC_AUDIT_OUT=$A/${T}_$c PRIMS_JAC_AUDIT_TIMES=436.0
    eval bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/DOE_C1_CONST ${T}JA_$c time_dim=436.5 $O ) &
  sleep 40
done
wait
{
for r in ${T}RS_BE ${T}RS_F ${T}RS_BE2 ${T}RS_F2 ${T}JA_SEP ${T}JA_BOTH; do echo "== $r $(grep -E 'termination|equipment_balance_max|separator_solves' $Q/runs/$r/run_status.txt | tr '\n' ' ')"; done
for r in ${T}RS_BE ${T}RS_F; do
  for f in monitor.csv equipment.csv conservation.csv fields.csv boundary_conditions.csv junction_transmission.csv; do
    a=$Q/runs/$r/$f; b=$Q/runs/${r}2/$f; [ -f $b ] || continue
    n=$(wc -l < $b); tail -n $((n-1)) $b > $W/b.csv; t0=$(sed -n 2p $b | cut -d, -f1)
    awk -F, -v t="$t0" 'NR>1 && f==0 && $1==t {f=1} f' $a > $W/a.csv
    if cmp -s $W/a.csv $W/b.csv; then echo "BITWISE $r $f ($((n-1)) rows)"; else echo "DIFF $r $f ($(wc -l < $W/a.csv) vs $((n-1)) rows)"; fi
  done
  cmp -s $Q/runs/$r/checkpoint.dat $Q/runs/${r}2/checkpoint.dat && echo "BITWISE $r checkpoint.dat" || echo "DIFF $r checkpoint.dat"
done
for f in $A/${T}_*_t*.csv; do
  echo "$(basename $f): $(awk -F, 'NR>1 && $13==0 {n++; if($10>m)m=$10; if($5==6 && $10>mb)mb=$10; if($11>e)e=$11} END{printf "columns %d, max rel diff %.2e, boundary cells %.2e, max ref err %.1e", n, m, mb, e}' $f)"; done
} > $Q/analysis/q25b_summary.txt 2>&1
cat $Q/analysis/q25b_summary.txt
bash $Q/jobs/doe24.sh b sens > $Q/logs/doe24.out 2>&1
