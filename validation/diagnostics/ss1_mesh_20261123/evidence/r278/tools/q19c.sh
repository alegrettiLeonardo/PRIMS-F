#!/bin/bash
# R27.8 queue 19c: KG_T3C17_N51 (K_E, prims_f_r278_g, 600 s), recusada pelo preflight na q19b porque o deck da corrida
# interrompida da q19 ainda existia (movido para decks/KG_T3C17_N51_q19cut.nml). Mesma configuração e horizonte da q19.
# Roda depois do fim da q19b (uma corrida pesada por vez); em seguida, a regressão LEGACY 8 pares de prims_f_r278_j.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
until [ -f $Q/logs/q19.DONE ] && ! pgrep -f 'q19b.sh' > /dev/null; do sleep 120; done
export QN=q19c BIN=$RES/bin/prims_f_r278_g
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q19c.log
KE="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' junction_t1_curve_events='FROZEN'"
RW="restart_write='ALL' checkpoint_interval_s=5.0"
run8 $RES/r277/runs/V5_T3C17_OSC KG_T3C17_N51 $KE $RW time_dim=600.0
T6=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
P=""; for x in STEP60 R27 C110SL LQ GFR_T4C06 GFR_T4C01 GFH_T3C05 T3C02_H; do P="$P r277/runs/QR_c_$x:QR_r278j_$x"; done
Q=$RES/r278 G=$RES/r278/guard bash $T6/qreg276.sh $RES/bin/prims_f_r278_j r278j $P
cat $RES/r278/logs/qreg_r278j.log >> $Q/logs/q19c.log 2>/dev/null
date > $Q/logs/q19c.DONE
