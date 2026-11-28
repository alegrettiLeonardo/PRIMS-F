#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
id=M26L_T4C05; [ -e /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/$id ] && exit 0
BIN26=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r26a bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/priority26.sh 150 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/rerun26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C05 $id "bendiksen_transition='LINEAR'"
echo "$(date -Is) $id exit $?" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
[ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/$id ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/$id >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/$id.compact.log 2>&1
