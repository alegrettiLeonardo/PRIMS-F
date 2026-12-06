#!/bin/bash
# R27.8 queue 11 (after q10). Fronts B and C with candidate K = rule J3 + junction_t1_acoustic_curve=INTEGRAL (R27.5 PROVEN fix of the 102.165 s stop), rule J3 (DYNAMIC_BURR + burr_probe_basis=FLOW_RATES +
# junction_trace_regime=ADJACENT_CELL, diagnostics on) from t = 0 on the R27.7 variant decks (V5_*). J3 differs from the
# FIXED control C5 only where a pipe cell is Taitel-Dukler unstable at its own flow rates; regime_flow_rates.csv records
# whether that ever happens (if not, the run IS the control trajectory: J3_T3C02 was bitwise equal to legacy).
# Horizons fixed BEFORE the runs: T3C17 600 s (P3.6 asks the 600 s transient), T4C07 900 s (as R27.7), T4C20 600 s.
# P3.6 hypotheses E/H on T3C17: N51 -> N101 and dt_max/2. P4 on T4C07: N51, N101, dt/2, dt/4, N201.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q11 BIN=$RES/bin/prims_f_r278_a
until [ -f $Q/logs/q10.DONE ]; do sleep 60; done
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q11.log
J3="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL'"
S17=$RES/r277/runs/V5_T3C17_OSC; S07=$RES/r277/runs/V5_T4C07_SS2; S20=$RES/r277/runs/V5_T4C20_STABLE
run8 $S17 K8_T3C17_J3_N51 $J3 time_dim=600.0
run8 $S07 K8_T4C07_J3_N51 $J3
run8 $S20 K8_T4C20_J3_N51 $J3 time_dim=600.0
run8 $S17 K8_T3C17_J3_N101 $J3 time_dim=600.0 nodes=101 n_riser=101
run8 $S07 K8_T4C07_J3_N101 $J3 nodes=101 n_riser=101
run8 $S17 K8_T3C17_J3_N51_DT2 $J3 time_dim=600.0 dt_max_s=0.03125
run8 $S07 K8_T4C07_J3_N51_DT2 $J3 dt_max_s=0.03125
run8 $S07 K8_T4C07_J3_N51_DT4 $J3 dt_max_s=0.015625
run8 $S07 K8_T4C07_J3_N201 $J3 nodes=201 n_riser=201
date > $Q/logs/q11.DONE
