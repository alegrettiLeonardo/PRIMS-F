#!/bin/bash
# record the 16:37 emergency (external), release the STOP file by renaming (record kept), restart guard25
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25; G=$Q/guard; I=$Q/incidents/DISK_EMERGENCY_20261127T1637.txt
{ echo "R25 incident 2026-11-27 16:37 (external to PRIMS-F)"
  echo "C: available 12946 MB (16:36:26) -> 3258 MB (16:37:00) in 34 s, i.e. ~9.7 GB; pagefile allocation 17945 -> 19137 MB"
  echo "(+1.2 GB; 20933 MB at 16:52), Windows commit 41.8 -> 43.9 GB; weg-linux VHDX 236356 MB unchanged; ext4 used unchanged."
  echo "No PRIMS-F solver was running (P14_GUARD_B5 had finished at 16:36:27); the guard wrote STOP_EMERGENCY (floor 5120 MB) and"
  echo "exited by design; nothing killed, nothing deleted. 16:52: C: 9931 MB available. Heavy campaigns stay paused (worst-rate"
  echo "criterion: C: >= ~12 GB); light fixtures only above floor + reserve + 2 GB."
  echo "--- guard samples 16:34-16:38"; awk -F'\t' 'NR==1 || ($1>="16:34:00" && $1<="16:38:00")' $G/samples.tsv
  echo "--- STOP file"; cat $G/STOP_EMERGENCY; } > $I
mv $G/STOP_EMERGENCY $G/STOP_EMERGENCY_20261127T1637.consumed
cd $Q; setsid nohup bash $Q/guard25.sh $Q/guard bin/prims_f > $Q/guard/guard.out 2>&1 < /dev/null &
sleep 8; pgrep -af '^bash .*guard25.sh' | cut -c1-100
echo "MAXRUN $(cat $G/MAXRUN) MAXHEAVY $(cat $G/MAXHEAVY) MAXLIGHT $(cat $G/MAXLIGHT)"; tail -1 $G/samples.tsv
