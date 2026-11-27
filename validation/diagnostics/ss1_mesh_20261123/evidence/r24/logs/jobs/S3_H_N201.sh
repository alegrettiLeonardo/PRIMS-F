#!/bin/bash
export BIN24=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r23_final
bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/rerun.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/S_E_N201 S3_H_N201 "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'" "bdf2_remap_history='RESTART'" "spatial_reconstruction='MUSCL'" "muscl_limiter='VANLEER'"
