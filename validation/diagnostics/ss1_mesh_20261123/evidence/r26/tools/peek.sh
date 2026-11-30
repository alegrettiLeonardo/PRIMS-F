#!/bin/bash
# generic peek helper: peek.sh CMD... is run with bash -c inside a script (no $ eaten by Git Bash)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
eval "$@"
