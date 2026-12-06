#!/bin/bash
# R27.8 queue 14 (after q13): P6.2 critical windows with candidate K. The R27.7 window decks (JC_*) already use
# junction_t1_acoustic_curve='INTEGRAL'; only the trace rule changes from BURR_TD/STATE to ADJACENT_CELL/FLOW_RATES.
# Windows and horizons are those of R27.7 (T3C05 BE 34.76 -> 64.70 s [9623 at 41.084 s in the fixture], T3C05 BDF2
# [9624 at 44.703 s], T3C11 BE 102.2 -> 330 s [9621 at 258.57 s in R27.6]).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q14 BIN=$RES/bin/prims_f_r278_a
until [ -f $Q/logs/q13.DONE ]; do sleep 60; done
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q14.log
KJ="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true."
run8 $RES/r277/runs/JC_T3C05_IM_B2 KW_T3C05_IM $KJ
run8 $RES/r277/runs/JC_T3C05_H2M_B2 KW_T3C05_H2M $KJ
run8 $RES/r277/runs/JC_T3C11_330_B2 KW_T3C11_330 $KJ
date > $Q/logs/q14.DONE
