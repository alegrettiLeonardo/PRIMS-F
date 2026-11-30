#!/bin/bash
# after the 08:38 emergency: C: cleaned by the user's decision (15.5 GB freed); guard restarted; killed runs resumed
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
df -h /mnt/c | tail -1
echo "$(date -Is) user-authorised cleanup freed 15.47 GB (Cargo caches 9.86 + 7.40 GB, temp dirs, own recycle bin); queue resumed" >> $Q/incidents/EMERGENCY_20261130T0838.txt
mv $Q/guard/STOP_EMERGENCY $Q/incidents/STOP_EMERGENCY_20261130T0838.txt
pgrep -f '[g]uard27.sh /home' || { setsid nohup bash $Q/guard27.sh $Q/guard > $Q/guard/guard_restart_0905.log 2>&1 < /dev/null & }
sleep 8; pgrep -af '[g]uard27.sh /home' | head -1; tail -1 $Q/guard/samples.tsv | cut -f1,2,12,13,14
export BIN27=$RES/bin/prims_f_r27e
for id in R27_T3C03 R27_T3C12 B27_T4C09 R27_T3C18; do
  [ -f $Q/runs/$id/restart.dat ] || { echo "no restart for $id"; continue; }
  if [ $id = B27_T4C09 ]; then BIN27=$RES/bin/prims_f_r27b bash $Q/launch27b.sh MEDIUM 400 resume $Q/runs/$id ${id}_R
  else bash $Q/launch27b.sh MEDIUM 400 resume $Q/runs/$id ${id}_R; fi
done
