#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
run() { local id=$1; shift; [ -e /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/$id ] && return; BIN26=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r26a bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/priority26.sh 10 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/rerun26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T3C04 $id time_dim=150.0 "$@"; echo "$(date -Is) $id exit $?" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log; }
run q04_GAS "gas_flux_bound_speed='GAS'" &
run q04_DT03 dt_max_s=0.03125 &
run q04_BDF2 "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'" "bdf2_remap_history='RESTART'" &
wait
