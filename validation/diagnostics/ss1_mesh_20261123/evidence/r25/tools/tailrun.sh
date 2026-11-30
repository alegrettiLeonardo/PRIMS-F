#!/bin/bash
# usage: tailrun.sh RUN_ID [N]  -> last N lines of the r25 run stdout (NUL stripped)
f=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25/runs/$1.stdout
tr -d '\000' < $f | tail -${2:-30}
