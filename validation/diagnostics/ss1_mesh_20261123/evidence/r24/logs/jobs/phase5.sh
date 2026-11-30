#!/bin/bash
# R24 phase 5 (after the 09:26 preventive stop): everything waits for the guard (PAUSE / PAUSE2 / STOP).
# 1. final regression ALONE (its baseline checks launch runs internally, one at a time);
# 2. then, at most 2 R24 runs at a time: GAS-bound A/B, resumed/remaining sensitivity, independent cases,
#    convergence N101/N201, remaining ablations, guard interruption test. Binary prims_f_r24_final (HEAD 39c461a).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R3=$RES/r23/runs; G=$Q/guard
export BIN24=$RES/bin/prims_f_r24_final
waitok() { while [ -f $G/PAUSE ] || ls $G/STOP_EMERGENCY $G/STOP_PREVENTIVE > /dev/null 2>&1 || [ "$(pgrep -c -f '^[^ ]*bin/prims_f')" -gt 0 ]; do sleep 60; done; }
waitok
FINALBIN=prims_f_r24_final bash $Q/jobs/final24.sh > $Q/logs/final24.out 2>&1
C="time_dim=1414.0 checkpoint_interval_s=20.0"
go() { eval bash $Q/jobs/slot3.sh bash $Q/rerun.sh $R3/DOE_C1_CONST "$@" & sleep 60; }
res() { bash $Q/jobs/slot3.sh bash $Q/resume.sh $1 $2 & sleep 60; }
go G1_BCREF_GAS $C "\"gas_flux_bound_speed='GAS'\""
res S_SEP_TAU10 S_SEP_TAU10_R
go S_SEP_TAU5_V0.2 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.2 separator_liquid_m3=0.1 separator_level_tau_s=5.0
go S_FEED_PR3.5 $C "\"gas_feed_model='VALVE'\"" feed_pressure_Pa=3.5e5
go S_SEP_V0.1 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.1 separator_liquid_m3=0.05 separator_level_tau_s=30.0
go S_SEP_V2 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=2.0 separator_liquid_m3=1.0 separator_level_tau_s=30.0
go S_SEP_TAU0 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.4 separator_liquid_m3=0.2 separator_level_tau_s=0.0
go S_FEED_PR8 $C "\"gas_feed_model='VALVE'\"" feed_pressure_Pa=8.0e5
go S_SEP_TAU120 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.4 separator_liquid_m3=0.2 separator_level_tau_s=120.0
go S_FEED_VOL $C "\"gas_feed_model='VOLUME_VALVE'\"" feed_pressure_Pa=4.0e5 feed_volume_m3=0.05
res IND_T4C8 IND_T4C8_R
RS=1.2040309482308293
bash $Q/jobs/slot3.sh bash $Q/rerun.sh $R3/BCREF_E_N51 IND_T4C11 time_dim=1000.0 Ps=273000.0 Tgas=290.55 jl=0.26 jg=0.10 \
  mul=$(python3 -c "print(997.05*0.26)") mug=$(python3 -c "print($RS*0.10)") "initial_u_file=''" "restart_write='LAST'" checkpoint_interval_s=20.0 &
sleep 60
export BIN24=$RES/bin/prims_f_r23_final
bash $Q/jobs/slot3.sh bash $Q/rerun.sh $R3/H1_F_N101_RESTART H2_F_N101_dt0.03125 dt_max_s=0.03125 & sleep 60
bash $Q/jobs/slot3.sh bash $Q/rerun.sh $R3/S_E_N201 S3_H_N201 "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'" "bdf2_remap_history='RESTART'" "spatial_reconstruction='MUSCL'" "muscl_limiter='VANLEER'" & sleep 60
bash $Q/jobs/slot3.sh bash $Q/rerun.sh $R3/P11T_FEE_SGR A_T100_noEQ "newton_linear_scaling='NONE'" & sleep 60
bash $Q/jobs/slot3.sh bash $Q/rerun.sh $R3/P11T_FEE_SGR A_T100_noSTR "eigen_gas_row='LAPACK'" & sleep 60
wait
date > $Q/jobs/phase5.DONE
