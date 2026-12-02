#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
cp $S/prio27b.sh $Q/; chmod +x $Q/prio27b.sh
# remove the two SEQ waiters that have not started (no token registered for them)
for pat in 'p0_rst6.sh' 'p3_prof.sh'; do
  for p in $(pgrep -f "[s]lot27b.sh SEQ 200 bash .*$pat"); do [ -f $Q/guard/seq/$p ] && echo "$pat already running ($p)" || { kill $p && echo "dequeued $pat ($p)"; }; done
done
sleep 1
pgrep -af '[p]3_prof.sh' | grep -v slot27b | head -2
bash $Q/prio27b.sh p0rst6 $Q/p0_rst6.sh
