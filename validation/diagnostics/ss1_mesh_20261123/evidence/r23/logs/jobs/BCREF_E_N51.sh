#!/bin/bash
export BIN23=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r23c
/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/job.sh BURR_ISOTHERMAL_SS1_ROBUST BCREF_E_N51 /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r13/decks/BEN_N51_dt0.125.nml "global_balance=.true." "time_dim=800.0" "dt_max_s=0.0625" "initial_u_file='/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r22/ic/U_ISO_N51_dp250.txt'" "restart_write='ALL'" "checkpoint_interval_s=5.0"
