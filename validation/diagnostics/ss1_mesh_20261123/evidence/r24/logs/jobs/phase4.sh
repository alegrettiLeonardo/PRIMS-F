#!/bin/bash
# R24 P1.1: effect of gas_flux_bound_speed='GAS' on the SS1 cycle of the current isothermal baseline (A/B with D1_CONST,
# same restart at 414 s, same window), binary r24d
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R3=$RES/r23/runs
export BIN24=$RES/bin/prims_f_r24d
bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/DOE_C1_CONST G1_BCREF_GAS time_dim=1414.0 checkpoint_interval_s=20.0 "gas_flux_bound_speed='GAS'"
date > $Q/jobs/phase4.DONE
