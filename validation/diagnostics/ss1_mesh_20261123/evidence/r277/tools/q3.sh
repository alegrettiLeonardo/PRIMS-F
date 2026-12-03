#!/bin/bash
# R27.7 queue 3 (five-regime qualification, after q2): one representative BBN 2010 case per experimental regime,
# from t = 0 (steady initial state of the deck), with the R27.4 qualified option set (that of r274 Z_T3C02_H) plus the
# R27.7 variant V = DYNAMIC_BURR (TAITEL_DUKLER, Bendiksen drift closure 2) + SUBCELL + junction_trace_regime=BURR_TD.
# No parameter is tuned per case: the only per-case inputs are the BBN table values already in the M26 decks.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r277/tools/env277.sh
O=$Q/logs/q3.log
while [ ! -f $Q/logs/q2.DONE ]; do sleep 60; done
export BIN=${BIN:?}
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $O
Z="initial_u_file='' domain_monitor='WARN' global_balance=.true. outlet_backflow='GAS_RESERVOIR' bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC' gas_limit_recovery='FACTORED' newton_liquid_update='ACTIVE_SET' liquid_flux_positivity='BOUND' junction_gas_reversal='MIRROR_H7R'"
V="$(dyn 2) junction_trace_regime='BURR_TD'"
run() { wait_launch || { echo "$(date +%T) $2 refused: $(may_launch)" >> $O; return; }; WALL=${WALL:-30000} bash $T/rerun276.sh "$@"; echo "$(date +%T) $2: $(grep -E '^status=|reached_time_s|regime_|junction_trace|termination' $Q/runs/$2/run_status.txt | tr '\n' ' ')" >> $O; }
run $RES/r26/runs/M26_T4C20 V5_T4C20_STABLE $Z $V "time_dim=600"
run $RES/r26/runs/M26_T3C17 V5_T3C17_OSC $Z $V "time_dim=900"
run $RES/r26/runs/M26_T4C07 V5_T4C07_SS2 $Z $V "time_dim=900"
run $RES/r26/runs/M26_T3C11 V5_T3C11_SS3 $Z $V "time_dim=600"
run $RES/r26/runs/M26_T3C02 V5_T3C02_SS1 $Z $V "time_dim=900"
# controls with the default closure (same option set Z), where no Z-set run exists
run $RES/r26/runs/M26_T4C20 C5_T4C20_STABLE $Z "time_dim=600"
run $RES/r26/runs/M26_T3C17 C5_T3C17_OSC $Z "time_dim=900"
run $RES/r26/runs/M26_T4C07 C5_T4C07_SS2 $Z "time_dim=900"
run $RES/r26/runs/M26_T3C11 C5_T3C11_SS3 $Z "time_dim=600"
date > $Q/logs/q3.DONE
