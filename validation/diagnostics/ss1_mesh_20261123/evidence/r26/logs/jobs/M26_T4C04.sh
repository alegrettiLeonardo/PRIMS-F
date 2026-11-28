#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/slot26.sh MEDIUM 266 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/rerun26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/BCREF_E_N51 M26_T4C04 Ps=265000.0 Tgas=291.15 jl=0.13 jg=0.1 mul=129.6165 mug=0.1204030948230829 time_dim=3520.0 initial_u_file=\'\' restart_write=\'LAST\' checkpoint_interval_s=50.0 
rc=$?; echo "$(date -Is) M26_T4C04 exit $rc" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
[ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C04 ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C04 >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/M26_T4C04.compact.log 2>&1
