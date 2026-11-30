#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
echo "== P0 final"; grep -E '^(PASS|FAIL|INFO|===)|^  rows' $Q/logs/p0rst6.bg.log 2>/dev/null | tail -14
echo "== campaign"
for d in $Q/runs/R27_* $Q/runs/B27_*; do [ -d $d ] || continue
  t=$(tail -1 $d/monitor.csv 2>/dev/null | cut -d, -f1 | awk '{printf "%.1f",$1}'); s=$(grep -E '^status=' $d/run_status.txt 2>/dev/null | cut -d= -f2)
  tr=$(grep -E '^termination_reason=' $d/run_status.txt 2>/dev/null | cut -d= -f2); ev=$(grep -E '^domain_event_starts=' $d/run_status.txt 2>/dev/null | cut -d= -f2)
  printf "%-12s t=%-8s status=%-5s %-28s ev=%s\n" $(basename $d) "$t" "$s" "$tr" "$ev"
done
tail -6 $Q/logs/finished.log 2>/dev/null
echo "== guard"; tail -1 $Q/guard/samples.tsv | cut -f1,2,7,12,13,14,16,17,18; echo "solvers $(pgrep -c -f '^[^ ]*bin/prims_f') tokens $(ls $Q/guard/seq | wc -l) queued $(pgrep -f '[s]lot27b.sh MEDIUM' | wc -l)"
cat $Q/guard/aux_kills.log 2>/dev/null | tail -2; ls $Q/guard/STOP_* 2>/dev/null
