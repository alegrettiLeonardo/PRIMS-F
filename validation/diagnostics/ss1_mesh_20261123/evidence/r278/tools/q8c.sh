#!/bin/bash
# R27.8 P4 queue (front C): spatial and temporal convergence of the SS1-SS2 boundary for T4C07 with the frozen R27.7
# variant (deck r277/decks/V5_T4C07_SS2.nml, binary prims_f_r277_c). Only the mesh or dt_max changes; horizon 900 s
# fixed before any result. Order: N101 -> dt/2 -> dt/4 -> N201 (N401 only if the trend requires it and cost allows).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q8c BIN=$RES/bin/prims_f_r277_c
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q8c.log
S=$RES/r277/runs/V5_T4C07_SS2
run8 $S C8_T4C07_N101 "nodes=101" "n_riser=101"
run8 $S C8_T4C07_N51_DT2 "dt_max_s=0.03125"
run8 $S C8_T4C07_N51_DT4 "dt_max_s=0.015625"
run8 $S C8_T4C07_N201 "nodes=201" "n_riser=201"
date > $Q/logs/q8c.DONE
