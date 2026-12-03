#!/bin/bash
# R27.7: classify the five-regime runs (frozen criteria) and rebuild the validation and confusion matrices.
cd ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r277
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
python3 -W ignore tools/r277_classify5.py classifier/R277_FIVE_REGIME_RUNS.json $(ls -d $RES/r277/runs/V5_* $RES/r277/runs/V5X_* $RES/r277/runs/C5_* 2>/dev/null | grep -v '\.') | cut -c1-210
python3 tools/r277_matrix5.py BBN2010_EXPERIMENTAL_CASES.csv classifier/r277 classifier/spec_r277.json
