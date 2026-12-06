#!/bin/bash
# R27.8 §3.10: diagnostic build prims_f_r278_sdiag (real64, -O2, same flags as r278_fdiag_build.sh) of a COPY of the
# repository sources (under $RES/r278/build_sdiag; repository untouched), patched by r278_sdiag_patch.py (one stderr
# line per failing return of t1s_curve_int_frozen). Never used in a campaign.
set -eu
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
B=$RES/r278/build_sdiag; rm -rf $B; mkdir -p $B/src $B/obj
cp $W/scr/*.f90 $B/src/
python3 $D/evidence/r278/tools/r278_sdiag_patch.py $B/src/module_simulate_pipe_riser.f90
MODS="mod_kinds mod_rootfinding mod_void_helpers module_flow_regime module_config module_lapack_small module_chexal_1992 module_closure_law module_find module_catenary module_steady_state module_jacobian module_matrix_roe module_roe_solver module_feed_contracts module_boundary_trace module_boundary_conditions module_solver_utils module_time_step module_active_set module_single_phase module_simulate_pipe_riser main"
cd $B; F="-std=f2018 -O2 -fimplicit-none -ffree-line-length-none -fopenmp -Jobj -Iobj"
for m in $MODS; do nice -n 10 gfortran $F -c src/$m.f90 -o obj/$m.o >> build.log 2>&1; done
gfortran -fopenmp -o $RES/bin/prims_f_r278_sdiag $(for m in $MODS; do echo obj/$m.o; done) -llapack -lblas >> build.log 2>&1
sha256sum $RES/bin/prims_f_r278_sdiag
