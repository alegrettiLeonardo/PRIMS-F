#!/bin/bash
# usage: rstat.sh RUN_ID...   progress / termination of r25 runs
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25
for r in "$@"; do
  printf '%-16s ' $r
  if [ -f $Q/runs/$r/run_status.txt ] && grep -q termination $Q/runs/$r/run_status.txt; then
    grep -h -E 'termination_reason|reached_time' $Q/runs/$r/run_status.txt | tr '\n' ' '; echo
  else
    tr -d '\0' < $Q/runs/$r.stdout 2>/dev/null | grep -a 't(s)=' | tail -1 | cut -c1-90; [ -f $Q/runs/$r.stdout ] || { echo; tail -2 $Q/logs/$r.log 2>/dev/null; }
  fi
done
pgrep -af '^[^ ]*bin/prims_f' | grep -o 'decks/[^ ]*' | tr '\n' ' '; echo
tail -1 $Q/guard/samples.tsv | cut -f1,2,7,13-16
