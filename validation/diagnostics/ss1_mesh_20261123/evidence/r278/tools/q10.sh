#!/bin/bash
# R27.8 queue 10 (after q9b): P3 modal-transient validation. Transients of the R27.7 control deck C5 (option set Z, FIXED
# stratified pipe; the junction rules of the ablation do not act in T3C17/T4C20) from the Newton steady state of lin8.sh
# with the U3 junction perturbation of r278_perturb_ic.py (eps 1e-3, 1e-4). Same binary as the linearization
# (prims_f_r277_c), same mesh (N51), perturbation_amplitude=0, horizon 300 s fixed BEFORE the runs. The fit of
# A exp(sigma t) cos(omega t + phi) + c (r278_modal_fit.py) is compared with the J_FULL rightmost pair; linear regime
# = the two amplitudes give the same sigma and omega.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q10 BIN=$RES/bin/prims_f_r277_c
until [ -f $Q/logs/q9b.DONE ]; do sleep 60; done
echo "$(date -Is) BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $Q/logs/q10.log
L=$Q/linmap
for c in T3C17 T4C20; do
  SRC=; for d in $RES/r277/runs/C5_${c}_*; do [ -d $d ] && SRC=$d && break; done
  for e in 1e-3 1e-4; do
    run8 $SRC P8_${c}_N51_e$e time_dim=300.0 nodes=51 n_riser=51 perturbation_amplitude=0.0 \
      "initial_u_file='$L/P8_${c}_N51_e$e.u'"
  done
done
date > $Q/logs/q10.DONE
