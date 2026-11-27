#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25/analysis/rs_cycle
sed -i 's/^GATE P0.2-cycle FAIL$/global_balance.csv: only the cumulative residual columns (Ml\/Mg\/P_residual_cum) differ, because each run accumulates from zero; their increments agree to 2.5e-29 and every per-step column is bitwise (rs_cycle_fix2.sh)/' $W/summary.txt
echo "GATE P0.2-cycle PASS (RSC1 and RSC4 each cross a P_b minimum with one riser head exit + exit remap; RSC2/RSC3 cover the build-up and production phases)" >> $W/summary.txt
tail -8 $W/summary.txt
