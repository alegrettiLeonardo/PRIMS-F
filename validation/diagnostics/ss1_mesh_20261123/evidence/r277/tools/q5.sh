#!/bin/bash
# R27.7 queue 5 (final candidate binary c = b + BURR_TD retry also at the lagged dissipation of the accepted state,
# with revert to the step-start trace closure when the alternative fails): T3C05 fixtures, then the bitwise
# regression with default options against the frozen R27.6 baseline (QR_k_*), then the five-regime runs of q3.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r277/tools/env277.sh
O=$Q/logs/q5.log
export BIN=${BIN:?}
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $O
run() { wait_launch || { echo "$(date +%T) $2 refused: $(may_launch)" >> $O; return; }; WALL=${WALL:-30000} bash $T/rerun276.sh "$@"; echo "$(date +%T) $2: $(grep -E '^status=|reached_time_s|regime_|junction_trace|termination' $Q/runs/$2/run_status.txt | tr '\n' ' ')" >> $O; }
SK="stratified_stability='BARNEA1991'"; JT="junction_trace_regime='BURR_TD'"
# JC_T3C05_IM_B2 was launched by q4 (same binary, same options); q4 was replaced by q5 to add the BDF2 (9624) and
# T3C11 (9621) windows before the regression.
run $RES/r276/runs/K_T3C05_H2M_IN JC_T3C05_H2M_B2 "$SK" $(dyn 2) "$JT"
run $RES/r276/runs/D_T3C11_330 JC_T3C11_330_B2 $(dyn 2) "$JT"
run $RES/r275/runs/X_T3C05_IM JC_T3C05_IM_B3 "$SK" $(dyn 3) "$JT"
P="r276/runs/QR_k_STEP60:QR_c_STEP60 r276/runs/QR_k_R27:QR_c_R27 r276/runs/QR_k_C110SL:QR_c_C110SL r276/runs/QR_k_LQ:QR_c_LQ r276/runs/QR_k_GFR_T4C06:QR_c_GFR_T4C06 r276/runs/QR_k_GFR_T4C01:QR_c_GFR_T4C01 r276/runs/QR_k_GFH_T3C05:QR_c_GFH_T3C05 r276/runs/QR_k_T3C02_H:QR_c_T3C02_H"
bash $T/qreg276.sh $BIN c $P
date > $Q/logs/q5.REG_DONE
Z="initial_u_file='' domain_monitor='WARN' global_balance=.true. outlet_backflow='GAS_RESERVOIR' bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC' gas_limit_recovery='FACTORED' newton_liquid_update='ACTIVE_SET' liquid_flux_positivity='BOUND' junction_gas_reversal='MIRROR_H7R'"
V="$(dyn 2) junction_trace_regime='BURR_TD'"
run $RES/r26/runs/M26_T4C20 V5_T4C20_STABLE $Z $V "time_dim=600"
run $RES/r26/runs/M26_T3C17 V5_T3C17_OSC $Z $V "time_dim=900"
run $RES/r26/runs/M26_T4C07 V5_T4C07_SS2 $Z $V "time_dim=900"
run $RES/r26/runs/M26_T3C11 V5_T3C11_SS3 $Z $V "time_dim=600"
run $RES/r26/runs/M26_T3C02 V5_T3C02_SS1 $Z $V "time_dim=900"
run $RES/r26/runs/M26_T4C20 C5_T4C20_STABLE $Z "time_dim=600"
run $RES/r26/runs/M26_T3C17 C5_T3C17_OSC $Z "time_dim=900"
run $RES/r26/runs/M26_T4C07 C5_T4C07_SS2 $Z "time_dim=900"
run $RES/r26/runs/M26_T3C11 C5_T3C11_SS3 $Z "time_dim=600"
date > $Q/logs/q5.DONE
