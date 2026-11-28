#!/bin/bash
# usage: fail2.sh RUN_ID -- compact failure anatomy: status, rejected statuses/stages, outlet j and Fr
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; d=$Q/runs/$1
grep -a -E '^(status|last_rejection_status|termination_reason|reached_time_s|gas_mass_min_cell_kg_m3|gas_flux_limited_face_evaluations|front_cell_final|last_seal_time_s)=' $d/run_status.txt | tr '\n' ' '; echo
awk -F, 'NR>1{print $8, $9, $10}' $d/rejected_proposals.csv 2>/dev/null | sort | uniq -c | sort -rn | head -4
tail -1 $d/monitor.csv | awk -F, '{jl=$11; jg=$12; j=jl+jg; printf "t=%.3f alpha_out=%.4f jl_out=%.4f jg_out=%.4f j_out=%.4f Fr_out=%.4f alpha_base=%.4f mdot_g_base=%.3e\n", $1, $10, jl, jg, j, j/sqrt(9.81*0.05254), $9, $30}'
