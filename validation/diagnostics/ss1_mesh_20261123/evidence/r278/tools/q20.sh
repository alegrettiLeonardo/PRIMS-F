#!/bin/bash
# R27.8 queue 20: configuração candidata FINAL K_F = K_E + junction_t1_frozen_recovery='NATURAL', binário
# prims_f_r278_k (r278_g + recuperação primitiva congelada repetida com as peças naturais e aceita só se as peças
# coincidem; causa da parada de KG_T4C18_N51 na partida, CRITICAL_FAILURES §3.7). Substitui q19b/q19c (K_E),
# interrompidas em 2026-12-04 14:35. Frente F: os cinco representativos e todos os casos são refeitos com a MESMA
# configuração final; nada é combinado com K_E. Mesmos casos, horizontes e ordem de q19 (fixados antes); prefixo KF_.
# Portão: regressão LEGACY 8 pares de r278_k bit a bit IDENTICAL; caso contrário, a fila para.
# Adaptação declarada antes dos resultados: o teste de restart bit a bit usa KF_T3C02 (t >= 580 s), porque KF_T3C11
# não alcança 580 s se repetir a parada de 97,10 s (limite de domínio, CRITICAL_FAILURES §3.6).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q20 BIN=$RES/bin/prims_f_r278_k
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q20.log
T6=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
P=""; for x in STEP60 R27 C110SL LQ GFR_T4C06 GFR_T4C01 GFH_T3C05 T3C02_H; do P="$P r277/runs/QR_c_$x:QR_r278k_$x"; done
Q=$RES/r278 G=$RES/r278/guard bash $T6/qreg276.sh $BIN r278k $P
cat $RES/r278/logs/qreg_r278k.log >> $Q/logs/q20.log 2>/dev/null
n=$(grep -c ': IDENTICAL' $RES/r278/logs/qreg_r278k.log)
if [ "$n" != 8 ]; then echo "$(date -Is) GATE FAIL: qreg r278k IDENTICAL $n/8 -> q20 stopped" >> $Q/logs/q20.log; exit 1; fi
echo "$(date -Is) GATE PASS: qreg r278k IDENTICAL 8/8" >> $Q/logs/q20.log
KF="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' junction_t1_curve_events='FROZEN' junction_t1_frozen_recovery='NATURAL'"
RW="restart_write='ALL' checkpoint_interval_s=5.0"
S11=$RES/r277/runs/V5_T3C11_SS3; S02=$RES/r277/runs/V5_T3C02_SS1
S17=$RES/r277/runs/V5_T3C17_OSC; S07=$RES/r277/runs/V5_T4C07_SS2; S20=$RES/r277/runs/V5_T4C20_STABLE
run8 $S11 KF_T3C11 $KF $RW
run8 $S02 KF_T3C02 $KF $RW
run8 $S17 KF_T3C17_N51 $KF $RW time_dim=600.0
run8 $S07 KF_T4C07_N51 $KF $RW
run8 $S20 KF_T4C20_N51 $KF $RW time_dim=600.0
V="closure_selection='DYNAMIC_BURR' burr_criterion='TAITEL_DUKLER' closure_pipe_drift=2"
run8 $RES/r26/runs/M26_T3C12 KF_T3C12_N51 $Z $V $KF time_dim=600.0
run8 $RES/r26/runs/M26_T4C18 KF_T4C18_N51 $Z $V $KF time_dim=600.0
run8 $RES/r26/runs/M26_T4C03 KF_T4C03_N51 $Z $V $KF time_dim=900.0
date > $Q/logs/q20R.DONE
run8 $S17 KF_T3C17_N101 $KF $RW time_dim=600.0 nodes=101 n_riser=101
run8 $S07 KF_T4C07_N101 $KF nodes=101 n_riser=101
run8 $S17 KF_T3C17_N51_DT2 $KF time_dim=600.0 dt_max_s=0.03125
run8 $S07 KF_T4C07_N51_DT2 $KF dt_max_s=0.03125
run8 $S07 KF_T4C07_N51_DT4 $KF dt_max_s=0.015625
run8 $S07 KF_T4C07_N201 $KF nodes=201 n_riser=201
KJ="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_curve_events='FROZEN' junction_t1_frozen_recovery='NATURAL'"
run8 $RES/r277/runs/JC_T3C05_IM_B2 KFW_T3C05_IM $KJ
run8 $RES/r277/runs/JC_T3C05_H2M_B2 KFW_T3C05_H2M $KJ
run8 $RES/r277/runs/JC_T3C11_330_B2 KFW_T3C11_330 $KJ
date > $Q/logs/q20A.DONE
# P6.6 profiling: K_F with r278_k vs K with r278_a, T3C02 20 s from t = 0
export BIN=$T8/timebin8.sh
S=$RES/r277/runs/V5_T3C02_SS1
KF20="$KF time_dim=20.0"
K20="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' time_dim=20.0"
export REALBIN=$RES/bin/prims_f_r278_k
echo "$(date -Is) REALBIN=$REALBIN sha256=$(sha256sum $REALBIN | cut -c1-16)" >> $Q/logs/q20.log
run8 $S PFF_N51_a $KF20
run8 $S PFF_N51_b $KF20
run8 $S PFF_N101_a $KF20 nodes=101 n_riser=101
run8 $S PFF_N101_b $KF20 nodes=101 n_riser=101
run8 $S PFF_N201 $KF20 nodes=201 n_riser=201
run8 $S PFF_N401 $KF20 nodes=401 n_riser=401
export REALBIN=$RES/bin/prims_f_r278_a
echo "$(date -Is) REALBIN=$REALBIN sha256=$(sha256sum $REALBIN | cut -c1-16)" >> $Q/logs/q20.log
run8 $S PFK_N51_a $K20
run8 $S PFK_N51_b $K20
run8 $S PFK_N101_a $K20 nodes=101 n_riser=101
run8 $S PFK_N101_b $K20 nodes=101 n_riser=101
RSTBIN=$RES/bin/prims_f_r278_k bash $T8/rst8.sh KF_T3C02 580 >> $Q/logs/q20.log 2>&1
for c in T3C17 T4C20; do for n in 51 101 201; do bash $T8/lin8t.sh $c $n >> $Q/logs/q20.log 2>&1; done; done
date > $Q/logs/q20.DONE
