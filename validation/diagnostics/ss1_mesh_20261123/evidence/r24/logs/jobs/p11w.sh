#!/bin/bash
# R24 P1.1: FLUX residual with the four R23 corrections + gas_flux_bound_speed='GAS', from t = 0 (P11V fixture, which
# stops at 66.57 s with the wave-speed bound). Diagnostic slot (decks/runs under r24/analysis/p11), binary r24d.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; O=$Q/analysis/p11
D=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123
mkdir -p $O/runs $O/decks
export BIN=$RES/bin/prims_f_r24d RUNS=$O/runs DECKS=$O/decks WINDOW_S=3600 MIN_ADVANCE_S=1e-5 BASE=$RES/r23/decks/P11V_FEE_SGR.nml NOTE="round 24 P1.1 GAS bound"
bash $Q/jobs/slotd.sh $D/run_preflight.sh P11W_FLUX_GAS ${1:-20000} time_dim=${2:-130.0} "gas_flux_bound_speed='GAS'" > $O/P11W.log 2>&1
tail -2 $O/P11W.log
grep -E "reached|termination|^status|mass_balance_max" $O/runs/P11W_FLUX_GAS/run_status.txt
