#!/bin/bash
# Inspect E7b_METER ASSEMBLY termination and final25 progress
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; b=$Q/runs/E7b_METER
echo "== run_status"; grep -v '^ *$' $b/run_status.txt | head -60
echo "== last_rejected_iteration"; cat $b/last_rejected_iteration.txt 2>/dev/null
echo "== stdout tail"; tr -d '\0' < $Q/runs/E7b_METER.stdout 2>/dev/null | tail -25 | cut -c1-200
echo "== equipment tail (feed cols)"; head -1 $b/equipment.csv; tail -4 $b/equipment.csv | cut -c1-400
echo "== inlet_contract"; cat $b/inlet_contract.txt
echo "== final25 summary"; cat $Q/final_r25/summary.txt; tail -5 $Q/final_r25/build.log
cat $Q/jobs/final25.sh | head -60
