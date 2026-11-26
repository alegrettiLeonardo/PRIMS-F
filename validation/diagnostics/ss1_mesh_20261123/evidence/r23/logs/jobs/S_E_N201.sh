#!/bin/bash
export BIN23=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r23a
/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/job.sh BURR_ISOTHERMAL_SS1_ROBUST S_E_N201 /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/baselines/fixtures/DLT_N201_dt0.125.nml "global_balance=.true." "restart_write='LAST'" "checkpoint_interval_s=20.0" "time_dim=650.0" "dt_max_s=0.0625" "initial_u_file=''" "closure_riser=2" "junction_seal_unqualified_riser=.true." "closure_geometry_cache='MEMO'"
