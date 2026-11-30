#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25
pgrep -af 'guard25|start_guard25|fix_guard_rate' | grep -v pgrep
echo "worst: $(cat $Q/guard/worst_rate_mbps 2>/dev/null) MAXRUN $(cat $Q/guard/MAXRUN) MAXHEAVY $(cat $Q/guard/MAXHEAVY)"
tail -2 $Q/guard/samples.tsv
pgrep -af '^[^ ]*bin/prims_f' | cut -c1-150
