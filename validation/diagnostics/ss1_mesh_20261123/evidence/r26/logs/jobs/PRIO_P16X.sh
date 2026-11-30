#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
for r in P16N_BEN P16N_BHAGWAT; do
  id=${r}_X; [ -e /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/$id ] && continue
  BIN26=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r25_final bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/priority26.sh 40 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/resume26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/$r $id time_dim=800.0 &
done
wait; echo "$(date -Is) P16N_X exit" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
