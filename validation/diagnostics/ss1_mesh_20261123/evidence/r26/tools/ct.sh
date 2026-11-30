#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
echo "$(date -Is) W26_E_N101 refused by the solver at start (ERROR STOP initial_u_file has fewer valid lines than physical cells): operator deck error (N51 initial-state file of BCREF with nodes=101); redundant with the R22 WAVE run S_E_N101, which is the reference used" >> $Q/incidents/dequeued.txt
tail -n +33 $Q/final_r26/summary.txt; ls $Q/final_r26; pgrep -af 'priority26.sh 20' | cut -c1-200 | head -2
