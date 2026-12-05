TT=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
. $TT/env278.sh
REPWALL=900 bash $TT/rep8r.sh KR_T4C07_N51_DT4 restart.dat R07DT4_K prims_f_r278_k 674.2 ""
grep -E 'status=|reached|termination|frozen_recovery|curve_step|refine' $Q/runs/R07DT4_K/run_status.txt
grep -E "frozen_recovery|curve_step|acoustic_substeps|curve_events|trace_regime|probe" $Q/decks/KR_T4C07_N51_DT4.nml
O=$Q/fdiag_kr07dt4; echo; cat $O/h4scan.csv.frzscan | cut -c1-200; echo; wc -l $O/h4scan.csv.frzfail; awk '{print $1,$2,$3,$4,$5,$6}' $O/h4scan.csv.frzfail | sort | uniq -c | sort -rn | head
