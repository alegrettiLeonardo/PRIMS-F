#!/bin/bash
# R27.8 queue 18 (after q17). Written 2026-12-03 16:10, before any q17 result.
# 1) P6.6 profiling N51 -> N101 -> N201 -> N401 of the FINAL candidate K_E (prims_f_r278_e) on T3C02 from t = 0, 20 s of
#    physical time (fixed before; the start-up transient, same physics at every mesh). Wall/CPU/RSS by /usr/bin/time -v
#    (timebin8.sh); steps, rejections, face and curve-event counters from run_status.txt. N51 and N101 twice. Nothing is
#    extrapolated. Before/after: the same decks with K (prims_f_r278_a, no FROZEN events), N51 and N101, so the cost of
#    the explicit event location is measured under equivalent conditions.
# 2) Mode-shape CSVs of the J_FULL dominant pair (lin8t.sh now writes L8T_*.mode.csv), T3C17 and T4C20, N51/N101/N201
#    (regenerable lin.bin, deleted at the end; same binary/steady states as lin8.sh).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
until [ -f $Q/logs/q17.DONE ]; do sleep 60; done
export QN=q18 BIN=$T8/timebin8.sh
S=$RES/r277/runs/V5_T3C02_SS1
KE="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' junction_t1_curve_events='FROZEN' time_dim=20.0"
K="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' time_dim=20.0"
export REALBIN=$RES/bin/prims_f_r278_e
echo "$(date -Is) REALBIN=$REALBIN sha256=$(sha256sum $REALBIN | cut -c1-16)" >> $Q/logs/q18.log
run8 $S PFE_N51_a $KE
run8 $S PFE_N51_b $KE
run8 $S PFE_N101_a $KE nodes=101 n_riser=101
run8 $S PFE_N101_b $KE nodes=101 n_riser=101
run8 $S PFE_N201 $KE nodes=201 n_riser=201
run8 $S PFE_N401 $KE nodes=401 n_riser=401
export REALBIN=$RES/bin/prims_f_r278_a
echo "$(date -Is) REALBIN=$REALBIN sha256=$(sha256sum $REALBIN | cut -c1-16)" >> $Q/logs/q18.log
run8 $S PFK_N51_a $K
run8 $S PFK_N51_b $K
run8 $S PFK_N101_a $K nodes=101 n_riser=101
run8 $S PFK_N101_b $K nodes=101 n_riser=101
# 3) P6.3 bitwise restart of K_E where the FROZEN curve events act (T3C11 572-600 s): restart of KE_T3C11 from its first
#    restart_step file with t >= 580 s to 600 s; all outputs after the restart step and the final checkpoint must be
#    identical bit for bit (check_restart.sh method). restart.dat is compared too; its next_checkpoint_s may differ by
#    one step (pre-existing R20 scheduling: the file is written before next_checkpoint_s is advanced).
bash $T8/rst8.sh KE_T3C11 580 >> $Q/logs/q18.log 2>&1
for c in T3C17 T4C20; do for n in 51 101 201; do bash $T8/lin8t.sh $c $n >> $Q/logs/q18.log 2>&1; done; done
date > $Q/logs/q18.DONE
