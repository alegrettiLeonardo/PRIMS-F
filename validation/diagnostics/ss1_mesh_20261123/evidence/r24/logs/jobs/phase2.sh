#!/bin/bash
# R24 phase 2 (after the 2^2 equipment design D1-D4): one-factor sensitivity of the synthetic equipment parameters and
# the independent BBN cases (P4.4). Binary r24c (identical to r24b for backward-Euler runs from a backward-Euler file).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R3=$RES/r23/runs
export BIN24=$RES/bin/prims_f_r24c
done4() { for r in D1_CONST D2_SEP D3_FEED D4_BOTH; do grep -q termination_reason $Q/runs/$r/run_status.txt 2>/dev/null || return 1; done; return 0; }
until done4; do sleep 60; done
C="time_dim=1414.0 checkpoint_interval_s=20.0"
go() { eval bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/DOE_C1_CONST "$@" & sleep 40; }
go S_SEP_V0.1 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.1 separator_liquid_m3=0.05 separator_level_tau_s=30.0
go S_SEP_V2 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=2.0 separator_liquid_m3=1.0 separator_level_tau_s=30.0
go S_SEP_TAU0 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.4 separator_liquid_m3=0.2 separator_level_tau_s=0.0
go S_SEP_TAU120 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.4 separator_liquid_m3=0.2 separator_level_tau_s=120.0
go S_FEED_PR3.5 $C "\"gas_feed_model='VALVE'\"" feed_pressure_Pa=3.5e5
go S_FEED_PR8 $C "\"gas_feed_model='VALVE'\"" feed_pressure_Pa=8.0e5
go S_FEED_VOL $C "\"gas_feed_model='VOLUME_VALVE'\"" feed_pressure_Pa=4.0e5 feed_volume_m3=0.05
RS=1.2040309482308293
ind() { id=$1; ps=$2; tk=$3; jl=$4; jg=$5
  mul=$(python3 -c "print(997.05*$jl)"); mug=$(python3 -c "print($RS*$jg)")
  bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/BCREF_E_N51 $id time_dim=1000.0 Ps=$ps Tgas=$tk jl=$jl jg=$jg mul=$mul mug=$mug \
    "initial_u_file=''" "restart_write='LAST'" checkpoint_interval_s=20.0 & sleep 40; }
ind IND_T4C8 269000.0 290.95 0.29 0.07
ind IND_T4C11 273000.0 290.55 0.26 0.10
wait
date > $Q/jobs/phase2.DONE
