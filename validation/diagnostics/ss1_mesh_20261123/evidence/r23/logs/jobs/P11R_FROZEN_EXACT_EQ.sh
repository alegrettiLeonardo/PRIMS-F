#!/bin/bash
export BIN23=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r23d
/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/rerun.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/P11_FROZEN_EXACT P11R_FROZEN_EXACT_EQ "initial_u_file=''" "restart_file='/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/P11_FROZEN_EXACT/restart_step993.dat'" "time_dim=130.0" "restart_write='OFF'" "gas_residual_scale='FLUX_FROZEN'" "gas_flux_jacobian='EXACT'" "newton_linear_scaling='EQUILIBRATED'"
