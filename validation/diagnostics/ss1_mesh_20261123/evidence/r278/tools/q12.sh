#!/bin/bash
# R27.8 queue 12 (after q11): second SS3 case and the independent cases, candidate K (J3 + INTEGRAL), from t = 0.
# Independent cases chosen BEFORE any R27.8 simulation of them (recorded in FIVE_REGIME_VALIDATION_MATRIX notes):
#  - OSC: T4C18 (Table 4, Ps 2.73 bar a, jg0 0.47, jl0 0.65) - other table and pressure than T3C17, well inside the OSC
#    region, R26 completed 1200 s (classified SS2: same divergence as T3C17), so the run isolates physics from failures;
#  - SS2: T4C03 (Table 4, jg0 0.50, jl0 0.32) - far from the SS1-SS2 boundary (T4C07 sits on it), R26 completed SS2.
# Decks: R26 M26_* + option set Z + DYNAMIC_BURR options of the R27.7 variant + J3 (exactly the V5 recipe of r277/q7).
# Horizons fixed before the runs: T3C12 600 s, T4C18 600 s, T4C03 900 s.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q12 BIN=$RES/bin/prims_f_r278_a
until [ -f $Q/logs/q11.DONE ]; do sleep 60; done
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q12.log
V="closure_selection='DYNAMIC_BURR' burr_criterion='TAITEL_DUKLER' closure_pipe_drift=2"
J3="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL'"
run8 $RES/r26/runs/M26_T3C12 K8_T3C12_J3_N51 $Z $V $J3 time_dim=600.0
run8 $RES/r26/runs/M26_T4C18 K8_T4C18_J3_N51 $Z $V $J3 time_dim=600.0
run8 $RES/r26/runs/M26_T4C03 K8_T4C03_J3_N51 $Z $V $J3 time_dim=900.0
date > $Q/logs/q12.DONE
