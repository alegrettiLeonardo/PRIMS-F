#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/slot26.sh MEDIUM 104 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/rerun26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/BCREF_E_N51 M26_T4C18 Ps=273000.0 Tgas=289.85 jl=0.65 jg=0.47 mul=648.0825 mug=0.5658945456684897 time_dim=1200.0 initial_u_file=\'\' restart_write=\'LAST\' checkpoint_interval_s=50.0 
rc=$?; echo "$(date -Is) M26_T4C18 exit $rc" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
[ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C18 ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C18 >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/M26_T4C18.compact.log 2>&1
