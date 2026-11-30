#!/bin/bash
# R26 P2.3: quadruple-precision reference of the MUSCL (pentadiagonal) Jacobian at the R21 exact state.
# Quad build of the CURRENT HEAD sources + worktree changes (wp = real128, r21_lapack_quad); deck = R21 EVQ2_MUSCL with
# a new out_dir; audit h_rel = 1e-12, gas columns h = 1e-6 U2 (R21 settings). Double-precision analytic counterpart:
# EVD_MUSCL_h1e-7 / ev_double_MUSCL_h1e-7 (R21, same state) and a fresh double run with the r26a binary.
set -u; exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26
D=$W/validation/diagnostics/ss1_mesh_20261123; J=$Q/quad; mkdir -p $J
if [ ! -x $RES/bin/prims_f_r26_quad ]; then
  bash $D/r21_quad_build.sh $W/scr $J/build > $J/build.out 2>&1; tail -2 $J/build.out
  cp $J/build/prims_f_quad $RES/bin/prims_f_r26_quad
fi
sha256sum $RES/bin/prims_f_r26_quad | cut -c1-16
for k in MUSCL FO; do
  sed -e "s|out_dir *= *'[^']*'|out_dir='$J/EVQ26_$k'|" -e "s|regime *= *'[^']*'|regime='EVQ26_$k'|" $RES/r21/decks/EVQ2_$k.nml > $J/EVQ26_$k.nml
done
grep -a -i -E "out_dir|initial_u_file|spatial_recon|muscl" $J/EVQ26_MUSCL.nml | head -5
cd $J
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
( PRIMS_JAC_AUDIT_OUT=$J/ev_quad_MUSCL_h1e-12.csv PRIMS_JAC_AUDIT_HREL=1e-12 PRIMS_JAC_AUDIT_U2CAP=1e-6 \
  bash $Q/priority26.sh 5 $RES/bin/prims_f_r26_quad $J/EVQ26_MUSCL.nml ) > $J/EVQ26_MUSCL.log 2>&1
tail -3 $J/EVQ26_MUSCL.log; wc -l $J/ev_quad_MUSCL_h1e-12.csv
echo "QUAD MUSCL DONE $(date -Is)"
