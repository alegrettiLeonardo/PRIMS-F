#!/bin/bash
# convergence queue, one job at a time, every launch through slotc.sh (global limit of 4 with the shared lock)
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24
# wait for the three jobs of the first queue (they hold 3 slots)
while pgrep -f "^[^ ]*bin/prims_f.*decks/(P04_9621_EXT|T4_E_dt0.015625|S3_F_N201)\.nml" > /dev/null; do
  [ "$(pgrep -fc '^[^ ]*bin/prims_f.*decks/(P04_9621_EXT|T4_E_dt0.015625|S3_F_N201)\.nml')" -le 0 ] && break
  # one camp job at a time: start the next only when none of the old ones is left... or when at most 0 remain
  sleep 60
done
for j in T4_F_dt0.015625 H2_F_N101_dt0.03125 S3_H_N201 N4_E_N401; do
  echo "$(date +%H:%M:%S) waiting slot for $j" >> $Q/jobs/campq.log
  bash $Q/jobs/slotc.sh bash $Q/jobs/$j.sh
  echo "$(date +%H:%M:%S) finished $j" >> $Q/jobs/campq.log
done
date > $Q/jobs/campq.DONE
