#!/bin/bash
# R27.8: quick status (running solvers, queue log tail, disk)
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh >/dev/null 2>&1
pgrep -af 'bin/prims_f' | grep -v pgrep | awk '{print $1, $2}' | sed "s#$RES/bin/##"
for p in $(pgrep -f 'bin/prims_f'); do readlink /proc/$p/cwd; done
tail -n 5 $Q/logs/q9.log 2>/dev/null | cut -c1-250
for r in "$@"; do f=$Q/runs/$r/run_status.txt; [ -f $f ] && echo "$r: $(grep -E '^status=|reached_time_s|termination_reason' $f | tr '\n' ' ')"; [ -f $Q/runs/$r/monitor.csv ] && echo "  last t=$(tail -n1 $Q/runs/$r/monitor.csv | cut -d, -f1-2)"; done
df -h / | tail -1
