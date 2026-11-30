#!/bin/bash
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
run() { local id=$1 bin=$2 src=$3; shift 3; [ -e /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/$id ] && return; BIN26=$bin bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/priority26.sh 20 bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/rerun26.sh $src $id "$@"; echo "$(date -Is) $id exit $?" >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/finished.log; [ -d /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/$id ] && bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/compact26.sh /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/$id >> /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/logs/$id.compact.log 2>&1; }
R25=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r25_final; R26=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r26a; SRC=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/BCREF_E_N51
NH=("riser_front='OFF'" "riser_head_outlet='CELL'" "riser_head_dissolve='OFF'" "riser_head_start='LIST'" "riser_head_exit='NONE'" "initial_u_file=''" time_dim=400.0)
run qBT_R25 $R25 $SRC time_dim=60.0 &
run qBT_R26 $R26 $SRC time_dim=60.0 &
wait
run D1625_WAVE /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r26_diag1625 /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/P11V_FEE_SGR time_dim=67.0 "restart_file='/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs/P11V_FEE_SGR/restart.dat'" "initial_u_file=''"
run X26_P218000 $R26 /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r22/runs/XR_P218000_REF &
run X26_BE_a05 $R26 /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r22/runs/XR_BE_a05 &
run M26L_T3C11 $R26 /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T3C11 "bendiksen_transition='LINEAR'" &
run M26G_T4C09 $R26 /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/runs/M26_T4C09 "gas_flux_bound_speed='GAS'" &
run P16N_BEN $R25 $SRC "${NH[@]}" &
run P16N_CHEXAL $R25 $SRC closure_riser=5 "${NH[@]}" &
run P16N_BHAGWAT $R25 $SRC closure_riser=3 "${NH[@]}" &
wait
