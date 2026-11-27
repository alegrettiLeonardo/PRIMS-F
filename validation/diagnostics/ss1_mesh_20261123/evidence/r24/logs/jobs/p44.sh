#!/bin/bash
# R24 P4.4: independent SS1 cases of the same facility (BBN 2010 Table 4, Ps = 2 bar g): case 8 and case 11, constant
# boundaries (equipment parameters unknown: nothing transported), Burr isothermal EOS, Euler, Roe, N51, dt 0.0625,
# from the discrete steady state of each deck + the standard seed. Starts after the equipment DOE.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R3=$RES/r23/runs
export BIN24=$RES/bin/prims_f_r24c
while [ ! -f $Q/jobs/doe24.DONE ]; do sleep 60; done
RS=1.2040309482308293    # P_std/(R T_std), 101300 Pa, 293.15 K (base of the deck)
c() { id=$1; ps=$2; tk=$3; jl=$4; jg=$5
  mul=$(python3 -c "print(997.05*$jl)"); mug=$(python3 -c "print($RS*$jg)")
  bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/BCREF_E_N51 $id time_dim=1000.0 Ps=$ps Tgas=$tk jl=$jl jg=$jg mul=$mul mug=$mug \
    "initial_u_file=''" "restart_write='LAST'" checkpoint_interval_s=20.0 &
  sleep 60; }
c IND_T4C8 269000.0 290.95 0.29 0.07
c IND_T4C11 273000.0 290.55 0.26 0.10
wait
date > $Q/jobs/p44.DONE
