#!/bin/bash
# R25 P0.2/P0.3/P2.1 qualification of separator_model='CRANFIELD' with prims_f_r25b (light runs):
#  restart bit for bit (BE and BDF2+RESTART, resumed from the 3rd restart file), Jacobian audit at 436 s.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; SRC=$RES/r24/runs/D1_CONST; T=q
export BIN25=$RES/bin/prims_f_r25b
A=$Q/analysis/jac_audit; W=$Q/analysis/tmp; mkdir -p $A $W
C="\"separator_model='CRANFIELD'\" cran_level_sp=0.5 cran_lc_kp=2.0 cran_lc_ti_s=60.0 cran_lv_tau_s=2.0 cran_lv_open_eq=0.5"
C="$C cran_ret_dz_m=8.0 cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 cran_pc_kc_perbar=1.0 cran_pc_ti_s=300.0 cran_pc_tau_s=5.0"
C="$C cran_pc_open_eq=0.4"
B2="\"time_scheme='BDF2'\" \"bdf2_admissibility='HISTORY'\" \"bdf2_remap_history='RESTART'\""
eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $SRC ${T}RS_BE time_dim=444.0 checkpoint_interval_s=5.0 $C &
sleep 20
eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $SRC ${T}RS_B2 time_dim=444.0 checkpoint_interval_s=5.0 $C $B2 &
wait
for r in ${T}RS_BE ${T}RS_B2; do
  f=$(ls $Q/runs/$r/restart_step*.dat | sort -V | sed -n 3p); echo "restart $r from $f"
  eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $Q/runs/$r ${r}2 "\"restart_file='$f'\"" "\"initial_u_file=''\"" &
  sleep 20
done
wait
( export PRIMS_JAC_AUDIT_OUT=$A/${T}_CRAN PRIMS_JAC_AUDIT_TIMES=436.0
  eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $SRC ${T}JA_CRAN time_dim=436.5 $C )
{
for r in ${T}RS_BE ${T}RS_B2 ${T}RS_BE2 ${T}RS_B22 ${T}JA_CRAN; do echo "== $r $(grep -E 'termination|equipment_balance_max' $Q/runs/$r/run_status.txt | tr '\n' ' ')"; done
for r in ${T}RS_BE ${T}RS_B2; do
  for f in monitor.csv equipment.csv cranfield.csv conservation.csv fields.csv boundary_conditions.csv junction_transmission.csv; do
    a=$Q/runs/$r/$f; b=$Q/runs/${r}2/$f; [ -f $b ] || continue
    n=$(wc -l < $b); tail -n $((n-1)) $b > $W/b.csv; t0=$(sed -n 2p $b | cut -d, -f1)
    awk -F, -v t="$t0" 'NR>1 && f==0 && $1==t {f=1} f' $a > $W/a.csv
    if cmp -s $W/a.csv $W/b.csv; then echo "BITWISE $r $f ($((n-1)) rows)"; else echo "DIFF $r $f ($(wc -l < $W/a.csv) vs $((n-1)) rows)"; fi
  done
  cmp -s $Q/runs/$r/checkpoint.dat $Q/runs/${r}2/checkpoint.dat && echo "BITWISE $r checkpoint.dat" || echo "DIFF $r checkpoint.dat"
done
for f in $A/${T}_*_t*.csv; do
  echo "$(basename $f): $(awk -F, 'NR>1 && $13==0 {n++; if($10>m)m=$10; if($5==6 && $10>mb)mb=$10; if($11>e)e=$11} NR>1 && $13!=0 {nf++} END{printf "columns %d (failed %d), max rel diff %.2e, boundary cells %.2e, max ref err %.1e", n, nf, m, mb, e}' $f)"
  awk -F, 'NR>1 && $13==0' $f | sort -t, -k10 -g -r | head -3 | cut -d, -f3-11
done
} > $Q/analysis/q25_summary.txt 2>&1
cat $Q/analysis/q25_summary.txt
