#!/bin/bash
# finalize: stop the final regression and every queued R27 job; no solver may start again (guard already stopped)
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
for pat in '[f]inal27.sh' '[p]rio_final27' '[j]obs/R27_' '[j]obs/B27_' '[s]lot27b.sh' '[r]erun27.sh' '[r]esume27.sh' '[r]un_preflight.sh' '[c]heck_r18_baseline' '[c]heck_restart' '[r]un_guarded.py' '[r]un_unit_tests.py'; do
  for p in $(pgrep -f "$pat"); do kill $p 2>/dev/null && echo "killed $pat $p"; done
done | sort | uniq -c | awk '{print $2, $3, "x" $1}' | sort -u | head -30
sleep 3
for p in $(pgrep -f "^[^ ]*bin/prims_f"); do kill $p && echo "killed solver $p"; done
sleep 2; echo "solvers left: $(pgrep -c -f '^[^ ]*bin/prims_f')  waiters left: $(pgrep -f '[s]lot27b' | wc -l)  guard: $(pgrep -f '[g]uard27.sh' | wc -l)"
cat $Q/final_r27/summary.txt 2>/dev/null
ls $Q/guard/STOP_* 2>/dev/null; cat $Q/guard/STOP_* 2>/dev/null
df -h /mnt/c | tail -1
