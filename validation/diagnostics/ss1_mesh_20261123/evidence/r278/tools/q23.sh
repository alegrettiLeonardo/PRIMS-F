#!/bin/bash
# R27.8 queue 23 (pré-registrada em 2026-12-06, antes de qualquer corrida com prims_f_r278_l):
# K_S = K_R + junction_t1_event_locate='CONTRACT' (correção causal opt-in do 9623 de KR_T4C07_N51_DT4 em 674,10 s;
# CRITICAL_FAILURES §3.10). Binário prims_f_r278_l. K_S é configuração SEPARADA: nada é combinado com K_R. A
# configuração final da rodada continua K_R (os cinco representativos não são repetidos nesta rodada).
#  1. Portão: regressão LEGACY bit a bit qreg276.sh, 8 pares, com r278_l. Sem 8/8 IDENTICAL a fila para.
#  2. Níveis de passo de T4C07 com K_S, mesmos horizontes (900 s) e decks de KR_: DT4 primeiro (o nível que falhou),
#     depois N51 e DT2. Regra: o pré-registro de SS1_SS2_BOUNDARY §3 vale sem alteração; para cada nível, a
#     identidade bit a bit com o KR_ correspondente (dados + steps.csv col. 1-12) é verificada e relatada.
# Espera a q22 terminar (uma execução pesada por vez).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q23
while [ ! -f $Q/logs/q22.DONE ]; do sleep 300; done
export BIN=$RES/bin/prims_f_r278_l
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q23.log
T6=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
Q=$RES/r278 G=$RES/r278/guard bash $T6/qreg276.sh $BIN r278l
cat $RES/r278/logs/qreg_r278l.log >> $Q/logs/q23.log 2>/dev/null
n=$(grep -c ': IDENTICAL' $RES/r278/logs/qreg_r278l.log)
if [ "$n" != 8 ]; then echo "$(date -Is) GATE FAIL: qreg r278l $n/8 -> q23 stopped" >> $Q/logs/q23.log; exit 1; fi
echo "$(date -Is) GATE PASS: qreg r278l IDENTICAL 8/8" >> $Q/logs/q23.log
KS="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' junction_t1_curve_events='FROZEN' junction_t1_frozen_recovery='NATURAL' junction_t1_curve_step='REFINE' junction_t1_event_locate='CONTRACT'"
S07=$RES/r277/runs/V5_T4C07_SS2
run8 $S07 KS_T4C07_N51_DT4 $KS dt_max_s=0.015625
run8 $S07 KS_T4C07_N51 $KS
run8 $S07 KS_T4C07_N51_DT2 $KS dt_max_s=0.03125
for p in N51_DT4 N51 N51_DT2; do
  # KR file as a PREFIX of the KS file (KR_T4C07_N51_DT4 stopped at 674,10 s); equal sizes = identical
  a=$Q/runs/KR_T4C07_$p; b=$Q/runs/KS_T4C07_$p; bad=""; longer=""
  for f in monitor.csv fields.csv conservation.csv junction_transmission.csv global_balance.csv; do
    sa=$(stat -c%s $a/$f); sb=$(stat -c%s $b/$f)
    cmp -s -n $sa $a/$f $b/$f || bad="$bad $f"; [ "$sa" = "$sb" ] || longer="$longer $f"; done
  cut -d, -f1-12 $a/steps.csv > /tmp/q23a.csv; cut -d, -f1-12 $b/steps.csv > /tmp/q23b.csv
  cmp -s -n $(stat -c%s /tmp/q23a.csv) /tmp/q23a.csv /tmp/q23b.csv || bad="$bad steps.csv(cols1-12)"
  echo "$(date +%T) KS_T4C07_$p vs KR_T4C07_$p: $([ -z "$bad" ] && echo "PREFIX_IDENTICAL (KS mais longo em:${longer:- nenhum})" || echo "DIFFERS:$bad")" >> $Q/logs/q23.log
done
date > $Q/logs/q23.DONE
