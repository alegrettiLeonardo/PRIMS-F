#!/bin/bash
export BIN23=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r23a
/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/job.sh BURR_ISOTHERMAL_SS1_ROBUST H1_F_N101_RESTART /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/baselines/fixtures/B14_BEN_N101.nml "global_balance=.true." "restart_write='LAST'" "checkpoint_interval_s=20.0" "time_dim=650.0" "dt_max_s=0.0625" "initial_u_file=''" "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'" "bdf2_remap_history='RESTART'"
