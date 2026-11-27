#!/bin/bash
# R24 phase 3: fast level control (the documented separator control) - mechanism of the experimental P_s drop during
# the blowdown (rise 8-12 s before the P_b minimum, minimum 9-13 s after). Exploratory, synthetic parameters, r24c.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R3=$RES/r23/runs
export BIN24=$RES/bin/prims_f_r24c
C="time_dim=1414.0 checkpoint_interval_s=20.0"
go() { eval bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/DOE_C1_CONST "$@" & sleep 40; }
go S_SEP_TAU10 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.4 separator_liquid_m3=0.2 separator_level_tau_s=10.0
go S_SEP_TAU5_V0.2 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.2 separator_liquid_m3=0.1 separator_level_tau_s=5.0
wait
date > $Q/jobs/phase3.DONE
