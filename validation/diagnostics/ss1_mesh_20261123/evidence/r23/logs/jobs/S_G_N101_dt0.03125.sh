#!/bin/bash
export BIN23=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r23c
/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/job.sh BURR_ISOTHERMAL_SS1_ROBUST S_G_N101_dt0.03125 /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/baselines/fixtures/B14_BEN_N101.nml "global_balance=.true." "time_dim=650.0" "dt_max_s=0.03125" "initial_u_file=''" "restart_write='LAST'" "checkpoint_interval_s=20.0" "spatial_reconstruction='MUSCL'" "muscl_limiter='VANLEER'"
