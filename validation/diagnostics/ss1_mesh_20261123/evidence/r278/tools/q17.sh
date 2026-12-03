#!/bin/bash
# R27.8 queue 17 (complemento técnico, frente F): configuração candidata FINAL K_E = K (J3 + INTEGRAL) +
# junction_t1_curve_events='FROZEN' (localização explícita dos eventos constitutivos da curva acústica com peças de
# Reynolds congeladas por sub-passo e deslizamento de Filippov; M = 2, o mesmo valor de K). Binário prims_f_r278_e.
# Substitui q11-q16 (canceladas antes de iniciar): "repetir os cinco casos representativos com a mesma configuração
# final" e "não combinar resultados de configurações distintas". Horizontes = os de q9b/q11/q12/q14 (fixados antes).
# Ordem: (1) regressão bit a bit do binário final (8 pares R27.5, padrão LEGACY); (2) cinco representativos;
# (3) independentes; (4) malha/passo; (5) janelas críticas R27.7; (6) perfilamento.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q17 BIN=$RES/bin/prims_f_r278_e
until [ -f $Q/logs/q10.DONE ]; do sleep 60; done
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q17.log
T6=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
P=""; for x in STEP60 R27 C110SL LQ GFR_T4C06 GFR_T4C01 GFH_T3C05 T3C02_H; do P="$P r277/runs/QR_c_$x:QR_r278e_$x"; done
Q=$RES/r278 G=$RES/r278/guard bash $T6/qreg276.sh $BIN r278e $P
cat $RES/r278/logs/qreg_r278e.log >> $Q/logs/q17.log 2>/dev/null
KE="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' junction_t1_curve_events='FROZEN'"
S11=$RES/r277/runs/V5_T3C11_SS3; S02=$RES/r277/runs/V5_T3C02_SS1
S17=$RES/r277/runs/V5_T3C17_OSC; S07=$RES/r277/runs/V5_T4C07_SS2; S20=$RES/r277/runs/V5_T4C20_STABLE
# KE_T3C11: restart files every 5 s (I/O only; recreated 2026-12-03 16:20 before start) for the K_E bitwise restart test of q18
run8 $S11 KE_T3C11 $KE "restart_write='ALL'" checkpoint_interval_s=5.0
run8 $S02 KE_T3C02 $KE
run8 $S17 KE_T3C17_N51 $KE time_dim=600.0
run8 $S07 KE_T4C07_N51 $KE
run8 $S20 KE_T4C20_N51 $KE time_dim=600.0
V="closure_selection='DYNAMIC_BURR' burr_criterion='TAITEL_DUKLER' closure_pipe_drift=2"
run8 $RES/r26/runs/M26_T3C12 KE_T3C12_N51 $Z $V $KE time_dim=600.0
run8 $RES/r26/runs/M26_T4C18 KE_T4C18_N51 $Z $V $KE time_dim=600.0
run8 $RES/r26/runs/M26_T4C03 KE_T4C03_N51 $Z $V $KE time_dim=900.0
run8 $S17 KE_T3C17_N101 $KE time_dim=600.0 nodes=101 n_riser=101
run8 $S07 KE_T4C07_N101 $KE nodes=101 n_riser=101
run8 $S17 KE_T3C17_N51_DT2 $KE time_dim=600.0 dt_max_s=0.03125
run8 $S07 KE_T4C07_N51_DT2 $KE dt_max_s=0.03125
run8 $S07 KE_T4C07_N51_DT4 $KE dt_max_s=0.015625
run8 $S07 KE_T4C07_N201 $KE nodes=201 n_riser=201
KJ="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_curve_events='FROZEN'"
run8 $RES/r277/runs/JC_T3C05_IM_B2 KEW_T3C05_IM $KJ
run8 $RES/r277/runs/JC_T3C05_H2M_B2 KEW_T3C05_H2M $KJ
run8 $RES/r277/runs/JC_T3C11_330_B2 KEW_T3C11_330 $KJ
date > $Q/logs/q17.DONE
