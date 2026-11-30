#!/bin/bash
# R27 P1.7: full reruns of the six family-B cases from t = 0, R26 effective decks + junction_seal_flux_scale='ACOUSTIC'
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
export BIN27=$RES/bin/prims_f_r27b
for c in T3C04 T4C09 T3C03 T4C02 T4C04 T4C06; do
  grep -v '^!' $RES/r26/decks/M26_$c.nml | grep -o 'time_dim=[^,]*' | head -1
  bash $Q/launch27.sh MEDIUM 400 rerun $RES/r26/runs/M26_$c B27_$c "junction_seal_flux_scale='ACOUSTIC'" "restart_write='LAST'"
done
