#!/bin/bash
# R27.8 P2: diagnostic build prims_f_r278_fdiag (real64, -O2, same flags as r278_quad_prep.sh) of a COPY of the
# repository sources (under $RES/r278/build_fdiag; repository untouched), patched by r278_fdiag_patch.py (face-failure
# dump of prepare_dissipation, g(z) sampling, H7 residual scan; all inert unless their environment variables are set).
# Never used in a campaign.
set -eu
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
B=$RES/r278/build_fdiag; rm -rf $B; mkdir -p $B/src $B/obj
cp $W/scr/*.f90 $B/src/
python3 $D/evidence/r278/tools/r278_fdiag_patch.py $B/src/module_simulate_pipe_riser.f90
# diagnostic only: allow junction_t1_acoustic_substeps > 1 with the INTEGRAL curve (t1s_curve_int already uses M = substeps
# when > 1; the repository parser refuses the combination)
python3 - $B/src/main.f90 <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
a = ("  if(junction_t1_acoustic_substeps/=1.and.trim(junction_t1_acoustic_curve)/='PIECEWISE') &" + chr(10) +
     "    error stop 'junction_t1_acoustic_substeps/=1 requires junction_t1_acoustic_curve=PIECEWISE'" + chr(10))
assert s.count(a) == 1
open(p, 'w').write(s.replace(a, ''))
PY
MODS="mod_kinds mod_rootfinding mod_void_helpers module_flow_regime module_config module_lapack_small module_chexal_1992 module_closure_law module_find module_catenary module_steady_state module_jacobian module_matrix_roe module_roe_solver module_feed_contracts module_boundary_trace module_boundary_conditions module_solver_utils module_time_step module_active_set module_single_phase module_simulate_pipe_riser main"
cd $B; F="-std=f2018 -O2 -fimplicit-none -ffree-line-length-none -fopenmp -Jobj -Iobj"
for m in $MODS; do nice -n 10 gfortran $F -c src/$m.f90 -o obj/$m.o >> build.log 2>&1; done
gfortran -fopenmp -o $RES/bin/prims_f_r278_fdiag $(for m in $MODS; do echo obj/$m.o; done) -llapack -lblas >> build.log 2>&1
sha256sum $RES/bin/prims_f_r278_fdiag
