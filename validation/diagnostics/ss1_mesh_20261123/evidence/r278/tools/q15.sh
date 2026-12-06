#!/bin/bash
# R27.8 queue 15 (after q14): targeted verification of K32 = candidate K with junction_t1_acoustic_substeps=32 (M = 32
# RK4 pressure sub-steps of the INTEGRAL curve; opt-in parser change of this round, binary prims_f_r278_b).
# Motivation (CRITICAL_FAILURES §3): K8_T3C11 stops with 9623 at 572.15 s because the H7 bridge residual is discontinuous
# in p_L1 at its root (jump of r1 = 1.3e-2 at M = 2, 3.1e-3 at M = 8: O(1/M), incomplete double-crossing screening of the
# INTEGRAL curve); from the same accepted state M = 32 completes to 600 s. Horizons fixed before: T3C11 600 s, T3C02 900 s.
# Then the legacy bit-identity of prims_f_r278_b on two historical pairs (the change is parser-only for accepted decks).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q15 BIN=$RES/bin/prims_f_r278_b
until [ -f $Q/logs/q14.DONE ]; do sleep 60; done
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q15.log
run8 $Q/runs/K8_T3C11 K32_T3C11 junction_t1_acoustic_substeps=32
run8 $Q/runs/K8_T3C02 K32_T3C02 junction_t1_acoustic_substeps=32
T6=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
bash $T6/qreg276.sh $BIN r278b r277/runs/QR_c_STEP60:QR_r278b_STEP60 r277/runs/QR_c_T3C02_H:QR_r278b_T3C02_H >> $Q/logs/q15.log 2>&1
date > $Q/logs/q15.DONE
