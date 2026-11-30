#!/bin/bash
# R24 P0.3: leave-one-out of the four R23 corrections of the FLUX gas residual (EXACT limiter Jacobian, FROZEN FLUX
# norm, EQUILIBRATED Newton solve, STRUCTURED gas row), from t = 0 (P11V fixture: all four reach 66.57 s) and from the
# 100 s state (P11T fixture: all four reach 130 s). One run at a time (slot2.sh), binary prims_f_r23_final (these
# options are unchanged in R24).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R3=$RES/r23/runs
export BIN24=$RES/bin/prims_f_r23_final SLOT_R24=0
for base in P11V_FEE_SGR P11T_FEE_SGR; do
  s=$([ $base = P11V_FEE_SGR ] && echo T0 || echo T100)
  bash $Q/jobs/slot2.sh bash $Q/rerun.sh $R3/$base A_${s}_noEXACT "gas_flux_jacobian='PSI'"
  bash $Q/jobs/slot2.sh bash $Q/rerun.sh $R3/$base A_${s}_noFROZEN "gas_residual_scale='FLUX'"
  bash $Q/jobs/slot2.sh bash $Q/rerun.sh $R3/$base A_${s}_noEQ "newton_linear_scaling='NONE'"
  bash $Q/jobs/slot2.sh bash $Q/rerun.sh $R3/$base A_${s}_noSTR "eigen_gas_row='LAPACK'"
done
for r in A_T0_noEXACT A_T0_noFROZEN A_T0_noEQ A_T0_noSTR A_T100_noEXACT A_T100_noFROZEN A_T100_noEQ A_T100_noSTR; do
  echo "$r $(grep -E 'reached_time_s|^status=|termination_reason|last_rejection_status' $Q/runs/$r/run_status.txt 2>/dev/null | tr '\n' ' ') $(tail -2 $Q/logs/$r.log | head -1 | cut -c1-120)"
done > $Q/analysis/p03_ablation.txt
cat $Q/analysis/p03_ablation.txt
