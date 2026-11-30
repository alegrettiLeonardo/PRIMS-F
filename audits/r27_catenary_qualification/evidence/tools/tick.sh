#!/bin/bash
# tick.sh SECONDS : wait (<= 570 s) then print a compact campaign summary
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; sleep ${1:-540}
done_=0; run=0; out=""
for d in $Q/runs/R27_* ; do [ -d $d ] || continue; n=$(basename $d)
  if [ -f $d/run_status.txt ]; then done_=$((done_+1)); s=$(grep -E '^status=' $d/run_status.txt | cut -d= -f2); out="$out ${n#R27_}:$s"
  elif pgrep -f "[r]uns/$n " > /dev/null || pgrep -f "[r]uns/$n\$" > /dev/null; then run=$((run+1)); fi; done
echo "$(date +%H:%M) R27 dirs with status: $done_ | running solvers $(pgrep -c -f '^[^ ]*bin/prims_f') | queued $(pgrep -f '[s]lot27b.sh MEDIUM' | wc -l)"
echo "finished:$out"
echo "C: $(df --output=avail -BM /mnt/c | tail -1) | guard $(tail -1 $Q/guard/samples.tsv | cut -f13) | final27 $( [ -f $Q/final_r27/DONE ] && echo DONE || echo pending) | STOP $(ls $Q/guard/STOP_* 2>/dev/null | wc -l)"
