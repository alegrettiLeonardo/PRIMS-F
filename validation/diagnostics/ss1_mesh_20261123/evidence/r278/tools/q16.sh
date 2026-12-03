#!/bin/bash
# R27.8 queue 16 (after q15): P6.6 profiling N51 -> N101 -> N201 -> N401 of candidate K (prims_f_r278_a, the binary of
# the five-regime runs) on T3C02 from t = 0, 20 s of physical time (fixed before; the start-up transient, same physics
# at every mesh). Wall/CPU/RSS by /usr/bin/time -v (timebin8.sh); steps, rejections, face counters from run_status.txt.
# Repetitions: N51 and N101 twice. Nothing is extrapolated.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q16 REALBIN=$RES/bin/prims_f_r278_a BIN=$T8/timebin8.sh
until [ -f $Q/logs/q15.DONE ]; do sleep 60; done
echo "$(date -Is) REALBIN=$REALBIN sha256=$(sha256sum $REALBIN | cut -c1-16)" >> $Q/logs/q16.log
S=$RES/r277/runs/V5_T3C02_SS1
K="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' time_dim=20.0"
run8 $S PF_N51_a $K
run8 $S PF_N51_b $K
run8 $S PF_N101_a $K nodes=101 n_riser=101
run8 $S PF_N101_b $K nodes=101 n_riser=101
run8 $S PF_N201 $K nodes=201 n_riser=201
run8 $S PF_N401 $K nodes=401 n_riser=401
date > $Q/logs/q16.DONE
