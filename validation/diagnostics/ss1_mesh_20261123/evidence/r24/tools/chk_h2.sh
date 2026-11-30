#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24
for d in H2_F_N101_dt0.03125 H2_F_N101_dt0.03125_R S_SEP_TAU5_V0.2; do
  for base in $Q/runs $Q; do
    if [ -d $base/$d ]; then echo "== $base/$d"; cat $base/$d/run_status.txt 2>/dev/null | head -5; tail -1 $base/$d/monitor.csv 2>/dev/null | cut -c1-80; fi
  done
done
ls $Q/runs | grep -i h2
pgrep -af prims_f | grep -v pgrep | head
df -h / /mnt/c | tail -2
