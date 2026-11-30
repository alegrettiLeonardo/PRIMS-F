#!/bin/bash
# usage: why.sh RUN_ID...  -> termination, last rejection, rejected-proposal status histogram, last junction record
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/runs
for id in "$@"; do
  d=$Q/$id; echo "######## $id"
  grep -E '^status=|reached_time_s|termination_reason|last_rejection_status|seal_events|unseal_events|front_cell_final' $d/run_status.txt | tr '\n' ' '; echo
  cat $d/last_rejected_iteration.txt 2>/dev/null | tr '\n' ' '; echo
  awk -F, 'NR>1{print $8","$9","$10}' $d/rejected_proposals.csv 2>/dev/null | sort | uniq -c | sort -rn | head -5
  tail -2 $d/junction_transmission.csv 2>/dev/null | cut -d, -f1,5,10,11,12 | tr -s ' '
  tail -1 $d/monitor.csv | cut -d, -f1,3,5,8,9,11,12 | tr -s ' '
done
