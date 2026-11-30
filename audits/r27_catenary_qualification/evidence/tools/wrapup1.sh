#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
touch $Q/guard/GUARD_EXIT; sleep 35; pgrep -af '[g]uard27' | head -2 || true
echo "$(date -Is) 13:29 preventive stop (commit 54.2/54.6 GB, C: 11.9 GB); R27_T3C02 stopped at 912.6 s; campaign closed by the user's decision to finalise; guard stopped" >> $Q/incidents/EMERGENCY_20261130T0838.txt
cp $Q/guard/STOP_PREVENTIVE $Q/incidents/STOP_PREVENTIVE_20261130T1329.txt 2>/dev/null
N=60 bash $S/matrix_now.sh 2>&1 | head -4
bash $S/cmp_t3c02.sh > $Q/analysis/T3C02_R27_vs_R26_window.txt 2>&1
bash $S/collect27.sh 2>&1 | tail -6
df -h /mnt/c | tail -1
