#!/bin/bash
# R25 P1.6/P2.5: test of the capacity mechanism found in E7c (feed volume between the choked V113 and the pipeline
# adds to the pipeline gas capacity; sealed build-up time ~ capacity). Predictions written BEFORE the runs
# (scratchpad r25/notes.md): E7d (V_f 0.02 m3, 10 kPa) -> T ~ 90 s; E7e (V_f 0.01 m3, 20 kPa) -> T ~ E7c (82 s).
# Sensitivity of synthetic parameters, not a calibration. Sequential: one LIGHT slot (the final regression uses the other).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; SRC=$RES/r24/runs/D1_CONST
export BIN25=$RES/bin/prims_f_r25b
O="time_dim=1014.0 field_interval_s=5.0 checkpoint_interval_s=20.0"
G="\"separator_model='CRANFIELD'\" cran_level_sp=0.5 cran_lv_tau_s=2.0 cran_lv_open_eq=0.5 cran_ret_dz_m=8.0 cran_pc_tau_s=5.0 cran_pc_open_eq=0.4"
LC="cran_lc_kp=2.0 cran_lc_ti_s=60.0"; PC="cran_pc_kc_perbar=1.0 cran_pc_ti_s=300.0"
eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $SRC E7d_V02 $O $G $LC cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC \
  "\"gas_feed_model='VOLUME_VALVE'\"" feed_pressure_Pa=3.0458e5 feed_volume_m3=0.02
eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $SRC E7e_DP20 $O $G $LC cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC \
  "\"gas_feed_model='VOLUME_VALVE'\"" feed_pressure_Pa=3.1458e5 feed_volume_m3=0.01
echo "DOE25e done $(date -Is)"
