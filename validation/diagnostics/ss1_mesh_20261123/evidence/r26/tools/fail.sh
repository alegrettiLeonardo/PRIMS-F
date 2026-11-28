#!/bin/bash
# usage: fail.sh RUN_ID   -- failure anatomy of an R26 run
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; d=$Q/runs/$1
grep -a -v -E '^(cpu|wall)' $d/run_status.txt | grep -a -i -E 'termination|reached|status|code|location|cell|face|reason|last|fail|proposal' | head -30
echo "-- stdout tail"; tr -d '\0' < $Q/runs/$1.stdout | grep -a -v '^ *$' | tail -15 | cut -c1-200
echo "-- rejected proposals tail"; tail -5 $d/rejected_proposals.csv 2>/dev/null | cut -c1-250; head -1 $d/rejected_proposals.csv 2>/dev/null | cut -c1-250
echo "-- last monitor"; tail -1 $d/monitor.csv | cut -d, -f1-12
