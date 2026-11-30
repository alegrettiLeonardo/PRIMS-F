#!/bin/bash
# R25 P2.1/P0.2 integration fixtures of separator_model='CRANFIELD' (light: 30 s from the 414 s state of BCREF_E_N51).
# CF_BE_A / CF_B2_A continuous (restart files every 2 s); CF_BE_B / CF_B2_B resumed from the restart file nearest 430 s;
# continuation compared bit for bit with the continuous run. Synthetic control parameters (declared, not fitted).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; W=$Q/analysis/cf_fix; SRC=$RES/r24/runs/D1_CONST
export BIN25=$RES/bin/prims_f_r25a
mkdir -p $W
C="separator_model='CRANFIELD' cran_level_sp=0.5 cran_lc_kp=2.0 cran_lc_ti_s=60.0 cran_lv_tau_s=2.0 cran_lv_open_eq=0.5"
C="$C cran_ret_dz_m=8.0 cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 cran_pc_kc_perbar=1.0 cran_pc_ti_s=300.0 cran_pc_tau_s=5.0"
C="$C cran_pc_open_eq=0.4 time_dim=444.0 checkpoint_interval_s=2.0"
B2="time_scheme='BDF2' bdf2_admissibility='HISTORY' bdf2_remap_history='RESTART'"
run() { bash $Q/slot25.sh LIGHT bash $Q/rerun.sh "$@"; }
run $SRC CF_BE_A $C &
run $SRC CF_B2_A $C $B2 &
wait
for k in BE B2; do
  a=$Q/runs/CF_${k}_A; grep -E 'termination|reached_time|equipment_balance_max|cranfield_final' $a/run_status.txt | sed "s/^/$k A: /"
  f=$(ls $a/restart_step*.dat | awk -F'step|.dat' '{print $(NF-1), $0}' | sort -n | awk 'NR>1' | while read s p; do echo "$s $p"; done | \
      awk -v t=430 'BEGIN{best=""} {print}' | head -0)
  # pick the restart file whose time is closest to 430 s (time = first field of the matching monitor row is not stored:
  # use the step number from the stdout trace)
  st=$(grep -a 't(s)=' $Q/runs/CF_${k}_A.stdout | awk '{t=$2+0; if(t>=430 && s=="") {s=$4}} END{print s}' | tr -dc 0-9)
  f=$(ls $a/restart_step*.dat | awk -F'restart_step|\\.dat' -v s=$st '{n=$2+0; d=n-s; if(d<0)d=-d; print d, $0}' | sort -n | head -1 | cut -d' ' -f2)
  echo "$k resume from $f (trace step near 430 s: $st)"
  extra=""; [ $k = B2 ] && extra="$B2"
  bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $a CF_${k}_B "restart_file='$f'" "initial_u_file=''" > /dev/null
  b=$Q/runs/CF_${k}_B; grep -E 'termination' $b/run_status.txt | sed "s/^/$k B: /"
  for x in monitor.csv conservation.csv fields.csv boundary_conditions.csv equipment.csv cranfield.csv; do
    [ -f $b/$x ] || { echo "$k missing $x"; continue; }
    n=$(wc -l < $b/$x); tail -n $((n-1)) $b/$x > $W/b.csv; t0=$(sed -n 2p $b/$x | cut -d, -f1)
    awk -F, -v t="$t0" 'NR>1 && f==0 && $1==t {f=1} f' $a/$x > $W/a.csv
    cmp -s $W/a.csv $W/b.csv && echo "$k BITWISE $x ($((n-1)) rows from $t0)" || echo "$k DIFF $x"
  done
  cmp -s $a/checkpoint.dat $b/checkpoint.dat && echo "$k BITWISE checkpoint.dat" || echo "$k DIFF checkpoint.dat"
done
