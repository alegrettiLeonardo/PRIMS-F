#!/bin/bash
export BIN23=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r23e
/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/rerun.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/P11S_FROZEN_EXACT_EQ P11T_FEE_SGR "initial_u_file=''" "restart_file='/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/P11S_FROZEN_EXACT_EQ/restart_step4103.dat'" time_dim=130.0 "restart_write='ALL'" checkpoint_interval_s=5.0 "eigen_gas_row='STRUCTURED'"
