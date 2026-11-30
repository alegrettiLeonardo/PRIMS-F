#!/bin/bash
# R25 P2.5/P2.6: incremental equipment investigation E3-E7 + one-factor sensitivities (synthetic, bounded parameters;
# nothing fitted). All from the 414 s state of BCREF_E_N51 (R24 D1_CONST deck: Burr isothermal, N51, BE), 600 s,
# compact outputs (fields every 5 s). E1 = R24 D1_CONST and E2 = R24 D2_SEP are reused (same state, same window).
# Runs go through slot25.sh LIGHT (footprint < 100 MB in the VHDX slack; at most 2 at a time; guard stops them).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; SRC=$RES/r24/runs/D1_CONST
export BIN25=$RES/bin/prims_f_r25b
O="time_dim=1014.0 field_interval_s=5.0 checkpoint_interval_s=20.0"
G="\"separator_model='CRANFIELD'\" cran_level_sp=0.5 cran_lv_tau_s=2.0 cran_lv_open_eq=0.5 cran_ret_dz_m=8.0 cran_pc_tau_s=5.0 cran_pc_open_eq=0.4"
NOLC="cran_lc_kp=1.0e-6 cran_lc_ti_s=0.0"          # fixed V126 opening (no level control)
LC="cran_lc_kp=2.0 cran_lc_ti_s=60.0"               # level PI
NOPC="cran_pc_kc_perbar=1.0e-6 cran_pc_ti_s=0.0"    # fixed vent opening (no pressure control)
PC="cran_pc_kc_perbar=1.0 cran_pc_ti_s=300.0"       # slow pressure PI
FEED="\"gas_feed_model='VOLUME_VALVE'\" feed_pressure_Pa=6.56e5 feed_volume_m3=0.01"   # Montgomery Eq. 3.32 rule
q() { id=$1; shift; eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $SRC $id $O $G "$@" & sleep 30; }
q E3_S104    $NOLC cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=1.0e4 $NOPC
q E4_S101    $NOLC cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $NOPC
q E5_LC      $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $NOPC
q E6_LCPC    $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC
q E7_FULL    $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC $FEED
q S6_V05     $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=0.5 $PC
q S6_V8      $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=8.0 $PC
q S6_PONLY   $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 cran_pc_kc_perbar=1.0 cran_pc_ti_s=0.0
q S6_PCFAST  $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 cran_pc_kc_perbar=4.0 cran_pc_ti_s=60.0
q S6_LCKP05  cran_lc_kp=0.5 cran_lc_ti_s=60.0 cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC
q S6_LCKP8   cran_lc_kp=8.0 cran_lc_ti_s=60.0 cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC
q S6_GL50    $LC   cran_gasline_dp_Pa=50.0 cran_s101_gas_m3=2.0 $PC
wait
echo "DOE25 done $(date -Is)"
