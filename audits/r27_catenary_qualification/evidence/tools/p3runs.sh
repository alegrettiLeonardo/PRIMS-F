#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
for d in R27_T3C03_R R27_T3C12_R R27_T3C02; do echo "$d t=$(tail -1 $Q/runs/$d/monitor.csv 2>/dev/null | cut -d, -f1) $(grep -E '^status=' $Q/runs/$d/run_status.txt 2>/dev/null)"; done
tail -1 $Q/guard/samples.tsv | cut -f1,2,5,6,13,14; echo "solvers $(pgrep -c -f '^[^ ]*bin/prims_f')"
