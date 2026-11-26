#!/bin/bash
export BIN23=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r23c
/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/rerun.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r21/runs/TR_B_N51_dt0.015625 P13_9621_RESTART "riser_head_dissolve='NO_JUMP'" "eigen_gas_row='STRUCTURED'" "front_split_start='ROBUST'" "riser_head_exit='REMAP'" "bdf2_remap_history='RESTART'" time_dim=130.0
