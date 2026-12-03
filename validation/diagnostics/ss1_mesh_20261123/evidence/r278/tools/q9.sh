#!/bin/bash
# R27.8 queue 9 (after J5_T3C02 of q8): junction-rule ablation. T3C02 (SS1 gate) for J4; T3C11 (SS3; legacy control C5
# fails 9624 at 102.16 s) for J2, J3, J4, J5 - the discriminating case, since in T3C02 no cell is Taitel-Dukler unstable
# at its flow rates and J2 = J3 = legacy there. Decks r277/decks/V5_*.nml, binary prims_f_r278_a, horizons as V5.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q9 BIN=$RES/bin/prims_f_r278_a
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q9.log
DG="burr_probe_diagnostics=.true."; FR="burr_probe_basis='FLOW_RATES'"
run8 $RES/r277/runs/V5_T3C02_SS1 J4_T3C02 "junction_trace_regime='CHARACTERISTIC'" $FR $DG
S=$RES/r277/runs/V5_T3C11_SS3
run8 $S J5_T3C11 $FR $DG
run8 $S J3_T3C11 "junction_trace_regime='ADJACENT_CELL'" $FR $DG
run8 $S J4_T3C11 "junction_trace_regime='CHARACTERISTIC'" $FR $DG
run8 $S J2_T3C11 "junction_trace_regime='ADJACENT_CELL'" $DG
date > $Q/logs/q9.DONE
