#!/bin/bash
# R25 P0.4: underflow halting from the accepted state at the failure (R23 P11V_FEE_SGR restart.dat, 66.5668 s, WAVE)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R3=$RES/r23/runs
export BIN25=$RES/bin/prims_f_r25b_uflow2
bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $R3/P11V_FEE_SGR U3_WAVE_66 time_dim=67.0 "restart_file='$R3/P11V_FEE_SGR/restart.dat'" "initial_u_file=''"
echo "== U3_WAVE_66"; grep -E 'termination|reached_time' $Q/runs/U3_WAVE_66/run_status.txt 2>/dev/null
tr -d '\0' < $Q/runs/U3_WAVE_66.stdout | grep -a -E 'Backtrace|at scr|t\(s\)=|ERROR|status' | head -24
