#!/bin/bash
# R27.8 queue 8 (replaces q8c after C8_T4C07_N101, which keeps running): P1 junction-selection ablation on T3C02 (SS1
# recovery gate, priority of the round), then the remaining P4 convergence runs of T4C07.
# J1 = R27.7 variant (BURR_TD, state basis); J2 = ADJACENT_CELL, state basis; J3 = ADJACENT_CELL, FLOW_RATES basis;
# J4 = CHARACTERISTIC, FLOW_RATES; J5 = BURR_TD, FLOW_RATES. All: DYNAMIC_BURR(TAITEL_DUKLER, Bendiksen) + SUBCELL + Z,
# deck r277/decks/V5_T3C02_SS1.nml, binary prims_f_r278_a, horizon 900 s (as V5), no per-case parameter.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q8 BIN=$RES/bin/prims_f_r278_a
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q8.log
S=$RES/r277/runs/V5_T3C02_SS1; DG="burr_probe_diagnostics=.true."
run8 $S D8_T3C02_J1_DIAG $DG "time_dim=400"
run8 $S J3_T3C02 "junction_trace_regime='ADJACENT_CELL'" "burr_probe_basis='FLOW_RATES'" $DG
run8 $S J5_T3C02 "burr_probe_basis='FLOW_RATES'" $DG
run8 $S J4_T3C02 "junction_trace_regime='CHARACTERISTIC'" "burr_probe_basis='FLOW_RATES'" $DG
run8 $S J2_T3C02 "junction_trace_regime='ADJACENT_CELL'" $DG
export BIN=$RES/bin/prims_f_r277_c; S=$RES/r277/runs/V5_T4C07_SS2
run8 $S C8_T4C07_N51_DT2 "dt_max_s=0.03125"
run8 $S C8_T4C07_N51_DT4 "dt_max_s=0.015625"
run8 $S C8_T4C07_N201 "nodes=201" "n_riser=201"
date > $Q/logs/q8.DONE
