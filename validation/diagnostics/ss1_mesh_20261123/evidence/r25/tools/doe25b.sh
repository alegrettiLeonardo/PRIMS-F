#!/bin/bash
# R25 P2.5: deferred one-factor sensitivities around E6 (same as doe25.sh, launched after the E series)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; SRC=$RES/r24/runs/D1_CONST
export BIN25=$RES/bin/prims_f_r25b
O="time_dim=1014.0 field_interval_s=5.0 checkpoint_interval_s=20.0"
G="\"separator_model='CRANFIELD'\" cran_level_sp=0.5 cran_lv_tau_s=2.0 cran_lv_open_eq=0.5 cran_ret_dz_m=8.0 cran_pc_tau_s=5.0 cran_pc_open_eq=0.4"
LC="cran_lc_kp=2.0 cran_lc_ti_s=60.0"; PC="cran_pc_kc_perbar=1.0 cran_pc_ti_s=300.0"
q() { id=$1; shift; [ -e $Q/decks/$id.nml ] && { echo "exists $id"; return; }; eval bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $SRC $id $O $G "$@" & sleep 30; }
q S6_V05     $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=0.5 $PC
q S6_GL50    $LC   cran_gasline_dp_Pa=50.0 cran_s101_gas_m3=2.0 $PC
q S6_PONLY   $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 cran_pc_kc_perbar=1.0 cran_pc_ti_s=0.0
q S6_PCFAST  $LC   cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 cran_pc_kc_perbar=4.0 cran_pc_ti_s=60.0
q S6_LCKP05  cran_lc_kp=0.5 cran_lc_ti_s=60.0 cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC
q S6_LCKP8   cran_lc_kp=8.0 cran_lc_ti_s=60.0 cran_gasline_dp_Pa=5.0 cran_s101_gas_m3=2.0 $PC
wait
echo "DOE25b done $(date -Is)"
