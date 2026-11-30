#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
mkdir -p $Q/stitched $Q/analysis
cd $W/validation/diagnostics/ss1_mesh_20261123/evidence/r26/tools && prlimit --as=3221225472 -- python3 $S/r27_matrix.py \
  $W/audits/r27_catenary_qualification/R26_CATENARY_BASELINE.json $Q/runs $W/validation/diagnostics/ss1_mesh_20261123/evidence/r26/tools \
  $Q/analysis/R27_CASE_MATRIX.csv $Q/analysis/r27_matrix_full.json 2>&1 | tail -${N:-46}
