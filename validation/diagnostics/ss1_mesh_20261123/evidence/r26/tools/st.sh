#!/bin/bash
# R26 campaign status: running solvers (id, t, wall), finished jobs, guard state
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26
date +%H:%M:%S
for p in $(pgrep -f '^[^ ]*bin/prims_f'); do
  id=$(tr '\0' ' ' < /proc/$p/cmdline | grep -o 'decks/[A-Za-z0-9_.]*' | head -1 | sed 's/decks\///;s/\.nml//')
  echo "RUN $id t=$(tail -1 $Q/runs/$id/steps.csv 2>/dev/null | awk -F, '{printf "%.1f wall %.0f", $2, $NF}')"
done
echo "finished:"; tail -${1:-12} $Q/logs/finished.log 2>/dev/null
for f in $Q/runs/*/run_status.txt; do d=$(dirname $f); id=$(basename $d); r=$(grep -a -m1 '^termination_reason' $f | cut -d= -f2); t=$(grep -a -m1 '^reached_time_s' $f | cut -d= -f2 | awk '{printf "%.1f",$1}'); echo "  $id $r $t"; done 2>/dev/null | sort | tail -60
echo "queued (waiting): $(ls $Q/jobs/*.sh | wc -l) jobs, started: $(ls -d $Q/runs/*/ | wc -l)"
tail -1 $Q/guard/samples.tsv | cut -f1,2,4,12,13,14,15,16
