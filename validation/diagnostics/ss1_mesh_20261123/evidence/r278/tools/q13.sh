#!/bin/bash
# R27.8 queue 13 (after q12): LEGACY_REGRESSION_GATE - the eight historical pairs with the R27.8 binary
# (prims_f_r278_a, default options) against the R27.7 references QR_c_* (themselves bit-identical to R27.5/R27.6),
# with the qreg276.sh rule (data files cmp-identical; run_status equal apart from timing lines).
exec < /dev/null
export RES=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123
export Q=$RES/r278 G=$RES/r278/guard
until [ -f $Q/logs/q12.DONE ]; do sleep 60; done
T6=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
P=""
for x in STEP60 R27 C110SL LQ GFR_T4C06 GFR_T4C01 GFH_T3C05 T3C02_H; do P="$P r277/runs/QR_c_$x:QR_r278_$x"; done
bash $T6/qreg276.sh $RES/bin/prims_f_r278_a r278 $P
date > $Q/logs/q13.DONE
