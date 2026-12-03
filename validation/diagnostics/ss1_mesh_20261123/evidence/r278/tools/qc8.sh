#!/bin/bash
# R27.8 frente C (complemento técnico): classe C do Jacobiano em quádrupla. Hipótese H_C1 (definida antes): as linhas C
# da recuperação estratificada e da célula de entrada são erro da REFERÊNCIA por diferenças, causado pela resolução da
# inversão alpha -> gamma (bissecção com xtol = max(4 eps, min(tol, 1e-12)) = 1e-12 também em real128), e não erro do
# Jacobiano montado. Teste discriminante: o mesmo estado com closure_geometry_cache='NEWTON' (gamma a 4 ulp da precisão
# do binário) e varredura de h. Previsto por H_C1: com NEWTON as linhas C somem em quádrupla para h = 1e-12 e o desvio
# deixa de escalar com 1/h; se persistirem com NEWTON, H_C1 é refutada e a causa está no Jacobiano ou noutra recuperação.
exec < /dev/null
T=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
RES=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123
while pgrep -f "qreg276.sh .*r278c|prims_f_r278_fdiag" > /dev/null; do sleep 30; done
J3="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES'"
S=$RES/r278/runs/J3_T3C02
HD=1e-5 HQ=1e-12 bash $T/r278_quad_audit.sh QC_J3N_h12 $S "restart_closure_change='REPLAY'" "closure_geometry_cache='NEWTON'" $J3
HD=1e-6 HQ=1e-9  bash $T/r278_quad_audit.sh QC_J3N_h9  $S "restart_closure_change='REPLAY'" "closure_geometry_cache='NEWTON'" $J3
HD=1e-4 HQ=1e-15 bash $T/r278_quad_audit.sh QC_J3N_h15 $S "restart_closure_change='REPLAY'" "closure_geometry_cache='NEWTON'" $J3
HD=1e-7 HQ=1e-6  bash $T/r278_quad_audit.sh QC_J3_h6   $S "restart_closure_change='REPLAY'" $J3
HD=1e-3 HQ=1e-15 bash $T/r278_quad_audit.sh QC_J3_h15  $S "restart_closure_change='REPLAY'" $J3
for i in QC_J3N_h12 QC_J3N_h9 QC_J3N_h15 QC_J3_h6 QC_J3_h15; do
  echo "== $i"; python3 $T/r278_jac_compare.py $RES/r278/quad/$i/jac_classes.csv $RES/r278/quad/$i/jacd.csv $RES/r278/quad/$i/jacq.csv
done
date > $RES/r278/logs/qc8.DONE
