#!/bin/bash
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26
cat $Q/jobs/G26_E_N101.args; echo; cat $Q/jobs/G26_E_N101.job
bash $Q/launch26.sh MEDIUM 120 rerun $RES/r23/runs/BCREF_E_N51 W26_E_N101 nodes=101 n_riser=101 time_dim=650.0
