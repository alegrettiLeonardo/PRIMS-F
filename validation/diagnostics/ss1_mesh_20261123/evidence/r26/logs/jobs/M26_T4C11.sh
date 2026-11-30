#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/slot26.sh MEDIUM 141 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/rerun26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/BCREF_E_N51 M26_T4C11 Ps=273000.0 Tgas=290.55 jl=0.26 jg=0.1 mul=259.233 mug=0.1204030948230829 time_dim=1730.0 initial_u_file=\'\' restart_write=\'LAST\' checkpoint_interval_s=50.0 
rc=$?; echo "$(date -Is) M26_T4C11 exit $rc" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
[ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C11 ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C11 >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/M26_T4C11.compact.log 2>&1
