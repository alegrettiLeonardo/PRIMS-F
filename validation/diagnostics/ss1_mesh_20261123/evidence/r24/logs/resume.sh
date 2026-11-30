#!/bin/bash
# usage: resume.sh RUN_ID NEW_ID   continue a killed run of r24 from its newest complete restart file (atomic writes:
# restart.dat / restart_stepN.dat are never partial). Prints the file used. Binary BIN24.
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24; r=$Q/runs/$1
f=$(ls -t $r/restart_step*.dat 2>/dev/null | head -1); [ -z "$f" ] && f=$r/restart.dat
[ -f "$f" ] || { echo "no restart file in $r"; exit 2; }
tail -c 8 "$f" | grep -q ENDPRIMS || { echo "restart file without end marker: $f"; exit 3; }
echo "resume $1 from $f"
bash $Q/rerun.sh $r $2 "restart_file='$f'" "initial_u_file=''"
