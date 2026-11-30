#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/slot26.sh MEDIUM 181 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/rerun26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/BCREF_E_N51 M26_T4C02 Ps=262000.0 Tgas=290.95 jl=0.11 jg=0.21 mul=109.6755 mug=0.2528464991284742 time_dim=2300.0 initial_u_file=\'\' restart_write=\'LAST\' checkpoint_interval_s=50.0 
rc=$?; echo "$(date -Is) M26_T4C02 exit $rc" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
[ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C02 ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C02 >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/M26_T4C02.compact.log 2>&1
