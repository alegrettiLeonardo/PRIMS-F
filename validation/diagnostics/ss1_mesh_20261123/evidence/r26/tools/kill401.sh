#!/bin/bash
# stop the N401 spatial point (cost) and record the incident with the measured rate
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
last=$(tail -1 $Q/runs/P3S_M401/steps.csv | awk -F, '{printf "t=%.2f s wall=%.0f s rate=%.5f s/s", $2, $NF, $2/$NF}')
for p in $(pgrep -f '^[^ ]*bin/prims_f.*P3S_M401'); do echo "kill solver $p"; kill $p; done
sleep 3; pgrep -af 'P3S_M401' | grep -v pgrep | cut -c1-120
echo "$(date -Iseconds) P3S_M401 stopped by operator (cost): $last; 650 s would need ~$(echo $last | awk -F'rate=' '{printf "%.0f", 650/$2/3600}') h; spatial levels N51/N101/N201 retained. Classified INDETERMINATE (cost), not a solver result." | tee -a $Q/incidents/P3S_M401_cost.txt
echo "P3S_M401" >> $Q/incidents/dequeued_ids.txt
