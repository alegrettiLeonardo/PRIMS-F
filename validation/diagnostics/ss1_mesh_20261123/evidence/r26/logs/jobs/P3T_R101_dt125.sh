#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/slot26.sh MEDIUM 70 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/rerun26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/runs/H2_F_N101_dt0.03125 P3T_R101_dt125 dt_max_s=0.125 
rc=$?; echo "$(date -Is) P3T_R101_dt125 exit $rc" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
[ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/P3T_R101_dt125 ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/P3T_R101_dt125 >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/P3T_R101_dt125.compact.log 2>&1
