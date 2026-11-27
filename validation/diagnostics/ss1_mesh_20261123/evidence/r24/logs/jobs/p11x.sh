#!/bin/bash
# R24 P1.1 qualification of gas_flux_bound_speed='GAS' (diagnostic slot, one run at a time, binary r24d):
#  P11W_EXT   FLUX residual + GAS bound, continued from the 130 s restart to 650 s (established cycles, conservation)
#  P11X_FG    FLOOR residual + GAS bound, 0 -> 650 s (effect of the bound alone)
#  P11X_FW    FLOOR residual + WAVE bound (reference, same deck), 0 -> 650 s
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; O=$Q/analysis/p11
D=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123
export BIN=$RES/bin/prims_f_r24d RUNS=$O/runs DECKS=$O/decks WINDOW_S=3600 MIN_ADVANCE_S=1e-5 NOTE="round 24 P1.1 GAS bound qualification"
BASE=$O/decks/P11W_FLUX_GAS.nml bash $Q/jobs/slotd.sh $D/run_preflight.sh P11W_EXT 40000 time_dim=650.0 \
  "restart_file='$O/runs/P11W_FLUX_GAS/restart.dat'" "initial_u_file=''" > $O/P11W_EXT.log 2>&1
BASE=$RES/r23/decks/P11V_FEE_SGR.nml bash $Q/jobs/slotd.sh $D/run_preflight.sh P11X_FG 40000 time_dim=650.0 \
  "gas_residual_scale='FLOOR'" "gas_flux_bound_speed='GAS'" > $O/P11X_FG.log 2>&1
BASE=$RES/r23/decks/P11V_FEE_SGR.nml bash $Q/jobs/slotd.sh $D/run_preflight.sh P11X_FW 40000 time_dim=650.0 \
  "gas_residual_scale='FLOOR'" > $O/P11X_FW.log 2>&1
for r in P11W_EXT P11X_FG P11X_FW; do echo "$r $(grep -E 'reached|termination|rejected_steps|mass_balance_max|gas_flux_limited_mass' $O/runs/$r/run_status.txt | tr '\n' ' ')"; done > $O/p11x_summary.txt
python3 /mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r23/r23_cycles.py $O/cycles_p11x.json 250 4 \
  FLUX_GAS=$O/runs/P11W_EXT FLOOR_GAS=$O/runs/P11X_FG FLOOR_WAVE=$O/runs/P11X_FW >> $O/p11x_summary.txt 2>&1
cat $O/p11x_summary.txt
