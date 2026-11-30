#!/bin/bash
# R25 P1.6/P2.5: E7b = E6 + metering volume DOWNSTREAM of the choked V113 (Montgomery topology: constant supply = deck
# gas flow through the critical needle valve, volume 0.01 m3 of pipework at about the inlet pressure, small restriction
# (pipework + check valve, 2 kPa at the mean flow) into the pipe). E7 (doe25.sh) placed the volume upstream of a choked
# restriction (constant flow, identical to E6).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; SRC=$RES/r24/runs/D1_CONST
export BIN25=$RES/bin/prims_f_r25b
O="time_dim=1014.0 field_interval_s=5.0 checkpoint_interval_s=20.0"
G="\"separator_model='CRANFIELD'\" cran_level_sp=0.5 cran_lv_tau_s=2.0 cran_lv_open_eq=0.5 cran_ret_dz_m=8.0 cran_pc_tau_s=5.0 cran_pc_open_eq=0.4"
LC="cran_lc_kp=2.0 cran_lc_ti_s=60.0"; PC="cran_pc_kc_perbar=1.0 cran_pc_ti_s=300.0"
eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $SRC E7b_METER $O $G $LC cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC \
  "\"gas_feed_model='VOLUME_VALVE'\"" feed_pressure_Pa=2.9658e5 feed_volume_m3=0.01
echo "DOE25c done $(date -Is)"
