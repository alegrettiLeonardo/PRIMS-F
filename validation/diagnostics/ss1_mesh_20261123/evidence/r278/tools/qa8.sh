#!/bin/bash
# R27.8 P2.5 audits (light, short solver invocations):
#  1. J3_T3C02 at 900 s: stratified pipe with a SUBCELL pipe front 3 cells from the junction (rule J3 = legacy path);
#  2. V5_T3C02 at 900 s again with real128 step 1e-9 (inlet-cell rows: separate reference contamination from error).
exec < /dev/null
T=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
RES=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123
J3="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES'"
bash $T/r278_quad_audit.sh QA_J3_T3C02_900 $RES/r278/runs/J3_T3C02 "restart_closure_change='REPLAY'" $J3
HD=1e-7 HQ=1e-9 bash $T/r278_quad_audit.sh QA_V5_T3C02_900H $RES/r277/runs/V5_T3C02_SS1 "restart_closure_change='REPLAY'"
for i in QA_J3_T3C02_900 QA_V5_T3C02_900H; do
  python3 $T/r278_jac_compare.py $RES/r278/quad/$i/jac_classes.csv $RES/r278/quad/$i/jacd.csv $RES/r278/quad/$i/jacq.csv
done
