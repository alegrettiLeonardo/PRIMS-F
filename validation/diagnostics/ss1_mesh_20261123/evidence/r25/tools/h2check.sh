#!/bin/bash
r=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/runs/H2_F_N101_dt0.03125
f=$(ls -t $r/restart_step*.dat 2>/dev/null | head -1); [ -z "$f" ] && f=$r/restart.dat
ls -la $f; tail -c 8 $f | grep -q ENDPRIMS && echo "end marker OK: $(basename $f)" || echo "NO end marker"
ls $r/restart_step*.dat 2>/dev/null | wc -l
