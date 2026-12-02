#!/bin/bash
# R27 P4.1: the 22 other cases of the R26 map (19 valid + T3C17 interrupted by cost + T4C08/T4C11 never run in R26)
# with the same R27 option set and binary r27e. T4C08/T4C11: R26 recipe (addt4.sh): base r23 BCREF_E_N51 + case
# overrides + time_dim = min(6000, max(1200, 10 Tref + 300)), Tref = max(T_exp, T_bbn).
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
export BIN27=$RES/bin/prims_f_r27e
R27O=("junction_seal_flux_scale='ACOUSTIC'" "bendiksen_transition='LINEAR'" "recovery_root_test='BRACKET'" "domain_monitor='WARN'")
for c in T3C02 T3C19 T3C21 T4C07 T4C10 T4C12 T3C15 T3C18 T4C03 T4C16 T4C18 T4C19 T3C14 T3C16 T3C20 T4C13 T4C14 T4C15 T4C20 T3C17; do
  bash $Q/launch27b.sh MEDIUM 400 rerun $RES/r26/runs/M26_$c R27_$c "${R27O[@]}"; sleep 1
done
# never run in R26
bash $Q/launch27b.sh MEDIUM 400 rerun $RES/r23/runs/BCREF_E_N51 R27_T4C08 Ps=269000.0 Tgas=290.95 jl=0.29 jg=0.07 mul=289.1445 \
  mug=0.08428216637615807 time_dim=1670.0 "initial_u_file=''" "restart_write='LAST'" checkpoint_interval_s=50.0 "${R27O[@]}"
bash $Q/launch27b.sh MEDIUM 400 rerun $RES/r23/runs/BCREF_E_N51 R27_T4C11 Ps=273000.0 Tgas=290.55 jl=0.26 jg=0.1 mul=259.233 \
  mug=0.1204030948230829 time_dim=1730.0 "initial_u_file=''" "restart_write='LAST'" checkpoint_interval_s=50.0 "${R27O[@]}"
