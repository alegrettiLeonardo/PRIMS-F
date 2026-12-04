#!/bin/bash
# R27.8 queue 21: configuração candidata FINAL K_R = K_F + junction_t1_curve_step='REFINE' (binário prims_f_r278_k).
# REFINE resolve KG_T3C17_N101 em 236,77 s (estágio RK4 de M = 2 fora do domínio do fechamento; CRITICAL_FAILURES §3.8)
# e tem 0 elevações nos demais reprodutores (com 0 elevações é bit a bit FIXED). Substitui q20 (K_F), cujo driver foi
# parado antes de qualquer corrida de caso; a regressão LEGACY 8 pares de r278_k (mesmo binário) iniciada pela q20 é o
# portão. Mesmos casos, horizontes e ordem de q19/q20 (fixados antes); prefixo KR_. Nada é combinado com K_E ou K_F.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q21 BIN=$RES/bin/prims_f_r278_k
until ! pgrep -f 'qreg276.sh' > /dev/null; do sleep 60; done
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q21.log
cat $RES/r278/logs/qreg_r278k.log >> $Q/logs/q21.log 2>/dev/null
n=$(grep -c ': IDENTICAL' $RES/r278/logs/qreg_r278k.log)
if [ "$n" != 8 ]; then echo "$(date -Is) GATE FAIL: qreg r278k IDENTICAL $n/8 -> q21 stopped" >> $Q/logs/q21.log; exit 1; fi
echo "$(date -Is) GATE PASS: qreg r278k IDENTICAL 8/8" >> $Q/logs/q21.log
KR="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' junction_t1_curve_events='FROZEN' junction_t1_frozen_recovery='NATURAL' junction_t1_curve_step='REFINE'"
RW="restart_write='ALL' checkpoint_interval_s=5.0"
S11=$RES/r277/runs/V5_T3C11_SS3; S02=$RES/r277/runs/V5_T3C02_SS1
S17=$RES/r277/runs/V5_T3C17_OSC; S07=$RES/r277/runs/V5_T4C07_SS2; S20=$RES/r277/runs/V5_T4C20_STABLE
run8 $S11 KR_T3C11 $KR $RW
run8 $S02 KR_T3C02 $KR $RW
run8 $S17 KR_T3C17_N51 $KR $RW time_dim=600.0
run8 $S07 KR_T4C07_N51 $KR $RW
run8 $S20 KR_T4C20_N51 $KR $RW time_dim=600.0
V="closure_selection='DYNAMIC_BURR' burr_criterion='TAITEL_DUKLER' closure_pipe_drift=2"
run8 $RES/r26/runs/M26_T3C12 KR_T3C12_N51 $Z $V $KR time_dim=600.0
run8 $RES/r26/runs/M26_T4C18 KR_T4C18_N51 $Z $V $KR time_dim=600.0
run8 $RES/r26/runs/M26_T4C03 KR_T4C03_N51 $Z $V $KR time_dim=900.0
date > $Q/logs/q21R.DONE
run8 $S17 KR_T3C17_N101 $KR $RW time_dim=600.0 nodes=101 n_riser=101
run8 $S07 KR_T4C07_N101 $KR nodes=101 n_riser=101
run8 $S17 KR_T3C17_N51_DT2 $KR time_dim=600.0 dt_max_s=0.03125
run8 $S07 KR_T4C07_N51_DT2 $KR dt_max_s=0.03125
run8 $S07 KR_T4C07_N51_DT4 $KR dt_max_s=0.015625
run8 $S07 KR_T4C07_N201 $KR nodes=201 n_riser=201
KJ="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_curve_events='FROZEN' junction_t1_frozen_recovery='NATURAL' junction_t1_curve_step='REFINE'"
run8 $RES/r277/runs/JC_T3C05_IM_B2 KRW_T3C05_IM $KJ
run8 $RES/r277/runs/JC_T3C05_H2M_B2 KRW_T3C05_H2M $KJ
run8 $RES/r277/runs/JC_T3C11_330_B2 KRW_T3C11_330 $KJ
date > $Q/logs/q21A.DONE
export BIN=$T8/timebin8.sh
S=$RES/r277/runs/V5_T3C02_SS1
KR20="$KR time_dim=20.0"
K20="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' time_dim=20.0"
export REALBIN=$RES/bin/prims_f_r278_k
echo "$(date -Is) REALBIN=$REALBIN sha256=$(sha256sum $REALBIN | cut -c1-16)" >> $Q/logs/q21.log
run8 $S PFR_N51_a $KR20
run8 $S PFR_N51_b $KR20
run8 $S PFR_N101_a $KR20 nodes=101 n_riser=101
run8 $S PFR_N101_b $KR20 nodes=101 n_riser=101
run8 $S PFR_N201 $KR20 nodes=201 n_riser=201
run8 $S PFR_N401 $KR20 nodes=401 n_riser=401
export REALBIN=$RES/bin/prims_f_r278_a
echo "$(date -Is) REALBIN=$REALBIN sha256=$(sha256sum $REALBIN | cut -c1-16)" >> $Q/logs/q21.log
run8 $S PFK_N51_a $K20
run8 $S PFK_N51_b $K20
run8 $S PFK_N101_a $K20 nodes=101 n_riser=101
run8 $S PFK_N101_b $K20 nodes=101 n_riser=101
RSTBIN=$RES/bin/prims_f_r278_k bash $T8/rst8.sh KR_T3C02 580 >> $Q/logs/q21.log 2>&1
for c in T3C17 T4C20; do for n in 51 101 201; do bash $T8/lin8t.sh $c $n >> $Q/logs/q21.log 2>&1; done; done
date > $Q/logs/q21.DONE
