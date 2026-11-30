#!/bin/bash
# R27 P1.7/P2.6: the 19 R26 failures (families B then A) from t = 0, R26 effective decks (same physics, mesh, time step,
# frozen classifier) + the R27 option set; binary r27e. Order: family B, then A.
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
export BIN27=$RES/bin/prims_f_r27e
sha256sum $BIN27 | cut -c1-64
for c in T3C03 T3C04 T4C02 T4C04 T4C06 T4C09 T3C11 T3C06 T3C05 T3C08 T3C12 T4C01 T4C05 T3C01 T3C07 T3C09 T3C10 T3C13 T4C17; do
  bash $Q/launch27b.sh MEDIUM 400 rerun $RES/r26/runs/M26_$c R27_$c "junction_seal_flux_scale='ACOUSTIC'" \
    "bendiksen_transition='LINEAR'" "recovery_root_test='BRACKET'" "domain_monitor='WARN'"
  sleep 1
done
