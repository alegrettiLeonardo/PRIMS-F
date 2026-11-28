#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/slot26.sh MEDIUM 60 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/resume26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/G26_E_N51 G26_E_N51_R 
rc=$?; echo "$(date -Is) G26_E_N51_R exit $rc" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
[ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/G26_E_N51_R ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/G26_E_N51_R >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/G26_E_N51_R.compact.log 2>&1
