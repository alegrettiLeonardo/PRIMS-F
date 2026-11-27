#!/bin/bash
# usage: resume.sh RUN_DIR NEW_ID [overrides...]  continue a killed run of ANY round from its newest complete restart
# file (atomic writes: restart.dat / restart_stepN.dat are never partial). Binary BIN25.
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25; r=$1; id=$2; shift 2
f=$(ls -t $r/restart_step*.dat 2>/dev/null | head -1); [ -z "$f" ] && f=$r/restart.dat
[ -f "$f" ] || { echo "no restart file in $r"; exit 2; }
tail -c 8 "$f" | grep -q ENDPRIMS || { echo "restart file without end marker: $f"; exit 3; }
echo "resume $r from $f"
bash $Q/rerun.sh $r $id "restart_file='$f'" "initial_u_file=''" "$@"
