#!/bin/bash
# R25 P1.6/P2.5: E7c = E6 + metering volume 0.01 m3 downstream of the choked V113, restriction (pipework + check valve)
# of 10 kPa at the mean flow. E7b (2 kPa) stopped at its first step: the restart state (R23, t = 414 s) has
# p_in = 2.9876e5 Pa > p_feed = 2.9658e5 Pa, so the restriction flow reverses (outside the qualified domain; reported
# as EQ_FEED_NOROOT because the Newton derivative of the reversed branch is not defined). 10 kPa keeps p_feed above the
# E6 maximum inlet pressure 2.9885e5 Pa at the restart; synthetic value (restriction not documented in the thesis).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; SRC=$RES/r24/runs/D1_CONST
export BIN25=$RES/bin/prims_f_r25b
O="time_dim=1014.0 field_interval_s=5.0 checkpoint_interval_s=20.0"
G="\"separator_model='CRANFIELD'\" cran_level_sp=0.5 cran_lv_tau_s=2.0 cran_lv_open_eq=0.5 cran_ret_dz_m=8.0 cran_pc_tau_s=5.0 cran_pc_open_eq=0.4"
LC="cran_lc_kp=2.0 cran_lc_ti_s=60.0"; PC="cran_pc_kc_perbar=1.0 cran_pc_ti_s=300.0"
eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $SRC E7c_METER10 $O $G $LC cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC \
  "\"gas_feed_model='VOLUME_VALVE'\"" feed_pressure_Pa=3.0458e5 feed_volume_m3=0.01
echo "DOE25d done $(date -Is)"
