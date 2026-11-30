#!/bin/bash
export BIN23=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r23b
/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/job.sh R21_SS1_BASELINE P11_FROZEN_EXACT /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r13/decks/BEN_N51_dt0.125.nml "time_dim=130.0" "dt_max_s=0.0625" "global_balance=.true." "restart_write='ALL'" "checkpoint_interval_s=10.0" "gas_residual_scale='FLUX_FROZEN'" "gas_flux_jacobian='EXACT'"
