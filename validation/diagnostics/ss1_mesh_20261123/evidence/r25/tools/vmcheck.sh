#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25
date -Is; uptime -s; cat /proc/uptime
pgrep -af 'guard25|slot25|cf_fixtures|rerun.sh|prims_f' | grep -v pgrep | cut -c1-140
tail -3 $Q/guard/guard.out; ls $Q/guard
ls -la --time-style=+%H:%M:%S $Q/logs | tail -4
tail -5 $Q/logs/CF_BE_B.log 2>/dev/null
