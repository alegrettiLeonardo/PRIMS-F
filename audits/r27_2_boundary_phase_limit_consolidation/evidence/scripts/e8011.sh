#!/bin/bash
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r272
mkdir -p $Q/e8011
for c in T4C01 T4C05; do echo "=== FA2_${c}_BRACKET (Tgas 291.55)"; nice -n 10 python3 $S/r272_closure.py replay $RES/r27/runs/FA2_${c}_BRACKET/checkpoint.dat $Q/e8011/FA2_${c}_BRACKET_r272 291.55 2>&1 | cut -c1-200; done
