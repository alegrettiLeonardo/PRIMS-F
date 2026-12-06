#!/bin/bash
# R27.8 P2.5: Jacobian audit (PRIMS_JAC_AUDIT_OUT: assembled block Jacobian of the first Newton iterate vs central
# differences of the SAME residual with Richardson extrapolation) on one state, in real64 and real128.
# usage: r278_quad_audit.sh ID SRC_RUN_DIR [extra deck overrides...]
#  1. prims_f_r278_txtw restarts from SRC/restart.dat (native) for one step and writes a TEXT restart (tokens);
#  2. prims_f_r278_txtr (real64, reads text) and prims_f_r278_quad (real128) restart from that text state and audit the
#     first Newton iterate (the regimes are those the probe decides on that accepted state, frozen in the step; the
#     differences are therefore classical derivatives within the branch). HREL 1e-5 (double), 1e-12 (quad, as R27.3).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
id=$1; SRC=$2; shift 2; O=$Q/quad/$id; mkdir -p $O
t0=$(awk -F= '/^reached_time_s/{print $2+0}' $SRC/run_status.txt)
t1=$(python3 -c "print($t0+0.0625)"); t2=$(python3 -c "print($t0+0.2)")
BIN=$RES/bin/prims_f_r278_txtw bash $T/rerun276.sh $SRC ${id}_CONV "restart_file='$SRC/restart.dat'" "time_dim=$t1" "restart_write='LAST'" "$@"
cp $Q/runs/${id}_CONV/restart.dat $O/text_restart.dat && python3 $D/r273_text_restart.py $O/text_restart.dat tokens
for k in d q; do
  if [ $k = d ]; then b=txtr; h=${HD:-1e-5}; else b=quad; h=${HQ:-1e-12}; fi
  PRIMS_JAC_AUDIT_OUT=$O/jac$k.csv PRIMS_JAC_AUDIT_HREL=$h BIN=$RES/bin/prims_f_r278_$b bash $T/rerun276.sh $SRC ${id}_$k \
    "restart_file='$O/text_restart.dat'" "time_dim=$t2" "restart_write='LAST'" "$@"
done
ls -la $O
