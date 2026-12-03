#!/bin/bash
# R27.8 queue 9b (after q9, before q10). J3 alone reproduces the legacy stop of T3C11 at 102.165 s (9624, bit-identical
# to C5_T3C11_SS3): the stop is the R27.5 root cause (piecewise linearized acoustic wave curve of the junction,
# T3C11_102165_ROOT_CAUSE PROVEN, fixed by the opt-in junction_t1_acoustic_curve='INTEGRAL', not part of option set Z).
# Candidate K = Z + DYNAMIC_BURR + J3 + INTEGRAL. Discriminating runs, horizons fixed before: T3C11 600 s (as V5), then
# T3C02 900 s (SS1 must be preserved with INTEGRAL).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q9b BIN=$RES/bin/prims_f_r278_a
until [ -f $Q/logs/q9.DONE ]; do sleep 30; done
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q9b.log
K="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL'"
run8 $RES/r277/runs/V5_T3C11_SS3 K8_T3C11 $K
run8 $RES/r277/runs/V5_T3C02_SS1 K8_T3C02 $K
date > $Q/logs/q9b.DONE
