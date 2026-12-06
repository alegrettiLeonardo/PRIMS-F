#!/bin/bash
# R27.8 queue 19b: continuação da q19 (K_E, prims_f_r278_g), mesma lista, horizontes e ordem, a partir de KG_T3C17_N51.
# q19 foi interrompida em 2026-12-04 00:10 após KG_T3C11 (6000 em 97,10 s); KG_T3C02 completou 900 s. Os candidatos
# ADAPTIVE (r278_i) e REFINE (r278_j) não resolvem 97,10 s (sem raiz H4 no domínio do fechamento, CRITICAL_FAILURES
# §3.6) e não são adotados: K_E permanece a configuração final. Já feitos e não repetidos: regressão 8/8, KG_T3C11,
# KG_T3C02. A corrida parcial interrompida de KG_T3C17_N51 foi movida para KG_T3C17_N51_q19cut (não apagada).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q19b BIN=$RES/bin/prims_f_r278_g
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q19.log
T6=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
KE="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' junction_t1_curve_events='FROZEN'"
RW="restart_write='ALL' checkpoint_interval_s=5.0"
S11=$RES/r277/runs/V5_T3C11_SS3; S02=$RES/r277/runs/V5_T3C02_SS1
S17=$RES/r277/runs/V5_T3C17_OSC; S07=$RES/r277/runs/V5_T4C07_SS2; S20=$RES/r277/runs/V5_T4C20_STABLE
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
