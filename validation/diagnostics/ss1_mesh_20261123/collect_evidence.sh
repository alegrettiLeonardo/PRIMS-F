#!/bin/bash
# Copy light evidence of this round into the repository (raw data stay in RES).
set -u
W=$(cd "$(dirname "$0")/../../.." && pwd)
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
E=$W/validation/diagnostics/ss1_mesh_20261123/evidence
mkdir -p $E/runs $E/analysis $E/env $E/ic
cp $RES/env/summary.txt $RES/env/environment.txt $E/env/ 2>/dev/null
cp $RES/env/unit_tests_summary.json $E/env/ 2>/dev/null
for d in $RES/runs/*/; do n=$(basename $d)
  case $n in INVALID_*) ;; esac
  mkdir -p $E/runs/$n
  for f in run_status.txt GUARD_STATUS.json OPERATOR_TERMINATED.txt last_rejected_iteration.txt closure_contract.txt; do
    [ -f $d/$f ] && cp $d/$f $E/runs/$n/; done
  [ -f $RES/decks/$n.nml ] && cp $RES/decks/$n.nml $E/runs/$n/
  [ -f $d/monitor.csv ] && gzip -9 -c $d/monitor.csv > $E/runs/$n/monitor.csv.gz
done
cp $RES/ic/*.json $E/ic/ 2>/dev/null
for sub in p01 p02 p03 p04 p12 lin; do
  [ -d $RES/$sub ] && { mkdir -p $E/analysis/$sub; cp $RES/$sub/*.json $RES/$sub/*.log $RES/$sub/*.md $E/analysis/$sub/ 2>/dev/null; }
done
cp $RES/lin/*.log $E/analysis/lin/ 2>/dev/null
du -sh $E
