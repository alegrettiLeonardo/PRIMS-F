#!/bin/bash
# R27.8 queue 19: configuração candidata FINAL K_E = K (J3 + INTEGRAL) + junction_t1_curve_events='FROZEN', M = 2,
# binário prims_f_r278_g (r278_e + contração diádica só para colchetar eventos; CRITICAL_FAILURES §3.5).
# Substitui q17/q18 (r278_e), interrompidas em 2026-12-03 21:40 depois de KE_T3C11 (47,136 s) e KE_T3C02 (398,96 s).
# Mesmos casos, horizontes e ordem de q17/q18 (fixados antes); prefixo KG_. Os representativos gravam restart a cada 5 s
# (só I/O: o agendamento do checkpoint não altera o passo, linha ~5911) para diagnosticar qualquer falha sem nova corrida.
# Começa só depois de q19.GO (criado manualmente após o reprodutor da parada de KE_T3C02 com r278_g).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q19 BIN=$RES/bin/prims_f_r278_g
until [ -f $Q/logs/q19.GO ]; do sleep 60; done
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q19.log
T6=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
P=""; for x in STEP60 R27 C110SL LQ GFR_T4C06 GFR_T4C01 GFH_T3C05 T3C02_H; do P="$P r277/runs/QR_c_$x:QR_r278g_$x"; done
Q=$RES/r278 G=$RES/r278/guard bash $T6/qreg276.sh $BIN r278g $P
cat $RES/r278/logs/qreg_r278g.log >> $Q/logs/q19.log 2>/dev/null
KE="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' junction_t1_curve_events='FROZEN'"
RW="restart_write='ALL' checkpoint_interval_s=5.0"
S11=$RES/r277/runs/V5_T3C11_SS3; S02=$RES/r277/runs/V5_T3C02_SS1
S17=$RES/r277/runs/V5_T3C17_OSC; S07=$RES/r277/runs/V5_T4C07_SS2; S20=$RES/r277/runs/V5_T4C20_STABLE
run8 $S11 KG_T3C11 $KE $RW
run8 $S02 KG_T3C02 $KE $RW
run8 $S17 KG_T3C17_N51 $KE $RW time_dim=600.0
run8 $S07 KG_T4C07_N51 $KE $RW
run8 $S20 KG_T4C20_N51 $KE $RW time_dim=600.0
V="closure_selection='DYNAMIC_BURR' burr_criterion='TAITEL_DUKLER' closure_pipe_drift=2"
run8 $RES/r26/runs/M26_T3C12 KG_T3C12_N51 $Z $V $KE time_dim=600.0
run8 $RES/r26/runs/M26_T4C18 KG_T4C18_N51 $Z $V $KE time_dim=600.0
run8 $RES/r26/runs/M26_T4C03 KG_T4C03_N51 $Z $V $KE time_dim=900.0
run8 $S17 KG_T3C17_N101 $KE time_dim=600.0 nodes=101 n_riser=101
run8 $S07 KG_T4C07_N101 $KE nodes=101 n_riser=101
run8 $S17 KG_T3C17_N51_DT2 $KE time_dim=600.0 dt_max_s=0.03125
run8 $S07 KG_T4C07_N51_DT2 $KE dt_max_s=0.03125
run8 $S07 KG_T4C07_N51_DT4 $KE dt_max_s=0.015625
run8 $S07 KG_T4C07_N201 $KE nodes=201 n_riser=201
KJ="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_curve_events='FROZEN'"
run8 $RES/r277/runs/JC_T3C05_IM_B2 KGW_T3C05_IM $KJ
run8 $RES/r277/runs/JC_T3C05_H2M_B2 KGW_T3C05_H2M $KJ
run8 $RES/r277/runs/JC_T3C11_330_B2 KGW_T3C11_330 $KJ
date > $Q/logs/q19A.DONE
# P6.6 profiling (as q18): K_E with r278_g vs K with r278_a, T3C02 20 s from t = 0
export BIN=$T8/timebin8.sh
S=$RES/r277/runs/V5_T3C02_SS1
KE20="$KE time_dim=20.0"
K20="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' time_dim=20.0"
export REALBIN=$RES/bin/prims_f_r278_g
echo "$(date -Is) REALBIN=$REALBIN sha256=$(sha256sum $REALBIN | cut -c1-16)" >> $Q/logs/q19.log
run8 $S PFG_N51_a $KE20
run8 $S PFG_N51_b $KE20
run8 $S PFG_N101_a $KE20 nodes=101 n_riser=101
run8 $S PFG_N101_b $KE20 nodes=101 n_riser=101
run8 $S PFG_N201 $KE20 nodes=201 n_riser=201
run8 $S PFG_N401 $KE20 nodes=401 n_riser=401
export REALBIN=$RES/bin/prims_f_r278_a
echo "$(date -Is) REALBIN=$REALBIN sha256=$(sha256sum $REALBIN | cut -c1-16)" >> $Q/logs/q19.log
run8 $S PFK_N51_a $K20
run8 $S PFK_N51_b $K20
run8 $S PFK_N101_a $K20 nodes=101 n_riser=101
run8 $S PFK_N101_b $K20 nodes=101 n_riser=101
# bitwise restart of K_E where FROZEN events act (KG_T3C11, first restart file with t >= 580 s, to 600 s)
RSTBIN=$RES/bin/prims_f_r278_g bash $T8/rst8.sh KG_T3C11 580 >> $Q/logs/q19.log 2>&1
for c in T3C17 T4C20; do for n in 51 101 201; do bash $T8/lin8t.sh $c $n >> $Q/logs/q19.log 2>&1; done; done
date > $Q/logs/q19.DONE
