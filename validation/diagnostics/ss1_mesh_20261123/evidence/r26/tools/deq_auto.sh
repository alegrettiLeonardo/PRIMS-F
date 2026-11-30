#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
for p in $(pgrep -f '[a]utolin.sh'); do kill $p && echo "autolin stopped ($p)"; done
for j in $Q/jobs/AUTO_M26L_*.sh; do id=$(basename $j .sh); rid=${id#AUTO_}
  [ -e $Q/runs/$rid ] && continue
  for p in $(pgrep -f "[j]obs/$id.sh"); do kill -- -$(ps -o pgid= -p $p | tr -d ' ') 2>/dev/null; done
  sleep 0.5; pgrep -f "[j]obs/$id.sh" > /dev/null && echo "$rid still alive" || { echo "$rid" >> $Q/incidents/dequeued_ids.txt; echo "$(date -Is) $rid dequeued by operator: 7 of 7 previous bendiksen_transition='LINEAR' reruns stopped in the same Fr_j = 3.5 band (family A) or at seal formation (family B); expected no new information for ~1 h of slot time" >> $Q/incidents/dequeued.txt; echo "$rid dequeued"; }
done
tail -3 $Q/logs/autolin.log
