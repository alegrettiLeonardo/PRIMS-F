#!/bin/bash
# R27.8: detach a queue script (setsid nohup), after stripping CR from the r278 tools. usage: launch8.sh qN.sh
T=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
LOGS=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r278/logs
sed -i 's/\r$//' $T/*.sh $T/*.py
setsid nohup bash $T/$1 > $LOGS/${1%.sh}.nohup 2>&1 < /dev/null &
disown
sleep 1
pgrep -af "$1" | grep -v launch8 | head -2
