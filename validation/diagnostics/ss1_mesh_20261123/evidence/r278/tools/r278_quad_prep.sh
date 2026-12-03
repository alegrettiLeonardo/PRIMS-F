#!/bin/bash
# R27.8 P2.5: diagnostic builds of the R27.8 sources for the quadruple-precision Jacobian audit (R27.3 pipeline):
#  prims_f_r278_txtw : real64, reads NATIVE restart files and writes TEXT ones (r273_text_restart.py write)
#  prims_f_r278_quad : real128 (r21_quad_build.sh), reads TEXT restart files (r273_text_restart.py read)
# Never used in a campaign; the repository sources are not modified (copies under $RES/r278/build).
set -eu
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
B=$RES/r278/build; rm -rf $B; mkdir -p $B/txtw_src $B/quad_src
cp $W/scr/*.f90 $B/txtw_src/; python3 $D/r273_text_restart.py $B/txtw_src write
MODS="mod_kinds mod_rootfinding mod_void_helpers module_flow_regime module_config module_lapack_small module_chexal_1992 module_closure_law module_find module_catenary module_steady_state module_jacobian module_matrix_roe module_roe_solver module_feed_contracts module_boundary_trace module_boundary_conditions module_solver_utils module_time_step module_active_set module_single_phase module_simulate_pipe_riser main"
mkdir -p $B/txtw_obj; cd $B
F="-std=f2018 -O2 -fimplicit-none -ffree-line-length-none -fopenmp -Jtxtw_obj -Itxtw_obj"
for m in $MODS; do gfortran $F -c txtw_src/$m.f90 -o txtw_obj/$m.o >> txtw_build.log 2>&1; done
gfortran -fopenmp -o $RES/bin/prims_f_r278_txtw $(for m in $MODS; do echo txtw_obj/$m.o; done) -llapack -lblas >> txtw_build.log 2>&1
# real64 text READER (r278_quad_audit.sh step 2): same as txtw with mode read -> prims_f_r278_txtr
cp $W/scr/*.f90 $B/quad_src/; python3 $D/r273_text_restart.py $B/quad_src read
bash $D/r21_quad_build.sh $B/quad_src $B/quad > $B/quad_sha.txt 2>&1
cp $B/quad/prims_f_quad $RES/bin/prims_f_r278_quad
sha256sum $RES/bin/prims_f_r278_txtw $RES/bin/prims_f_r278_quad
