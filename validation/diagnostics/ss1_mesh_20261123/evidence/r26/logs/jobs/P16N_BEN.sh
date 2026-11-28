#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/slot26.sh MEDIUM 40 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/rerun26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/BCREF_E_N51 P16N_BEN riser_front=\'OFF\' riser_head_outlet=\'CELL\' riser_head_dissolve=\'OFF\' riser_head_start=\'LIST\' riser_head_exit=\'NONE\' initial_u_file=\'\' time_dim=400.0 
rc=$?; echo "$(date -Is) P16N_BEN exit $rc" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log
[ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/P16N_BEN ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/P16N_BEN >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/P16N_BEN.compact.log 2>&1
