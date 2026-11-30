#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/slot26.sh HEAVY 120 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/resume26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/runs/H2_F_N101_dt0.03125 P3T_R101_dt03 
rc=$?; echo "$(date -Is) P3T_R101_dt03 exit $rc" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
[ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/P3T_R101_dt03 ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/P3T_R101_dt03 >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/P3T_R101_dt03.compact.log 2>&1
