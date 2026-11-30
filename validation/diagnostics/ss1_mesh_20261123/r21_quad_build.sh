#!/bin/bash
# usage: r21_quad_build.sh SRC_DIR OUT_DIR
# Round 21 (P0.5): quadruple-precision diagnostic build of the PRIMS-F sources. The kind parameter wp of
# mod_kinds.f90 is set to real128 in a copy of the sources (literals 1.0_wp and real(x,wp) follow it), and the three
# LAPACK routines used by the solver are replaced by r21_lapack_quad.f90 (DGEEV 3x3, DGESV, DGBSV in binary128).
# The binary is a reference for the Jacobian audits only (PRIMS_JAC_AUDIT_OUT / _HREL / _U2CAP); it is never used
# in a campaign. Initial states must carry U1 as one exact value (r21_u_to_quad.py), since a double DELTA low word
# exceeds ulp(U1) in binary128 and is refused by the reader.
set -eu
H=$(cd "$(dirname "$0")" && pwd)
SRC=${1:?source directory (scr)}; OUT=${2:?output directory}
rm -rf "$OUT"; mkdir -p "$OUT/src" "$OUT/obj"
cp "$SRC"/*.f90 "$OUT/src/"; cp "$H/r21_lapack_quad.f90" "$OUT/src/lapack_quad.f90"
sed -i -e "s/wp *= *real64/wp = real128/" -e "s/only: real64, int32/only: real64, real128, int32/" "$OUT/src/mod_kinds.f90"
grep -q "wp = real128" "$OUT/src/mod_kinds.f90"
cd "$OUT"
MODS="mod_kinds mod_rootfinding mod_void_helpers module_flow_regime module_config module_lapack_small module_chexal_1992 module_closure_law module_find module_catenary module_steady_state module_jacobian module_matrix_roe module_roe_solver module_feed_contracts module_boundary_trace module_boundary_conditions module_solver_utils module_time_step module_active_set module_single_phase module_simulate_pipe_riser main"
F="-std=f2018 -O2 -fimplicit-none -ffree-line-length-none -fopenmp -Jobj -Iobj"
gfortran -std=f2018 -O2 -c src/lapack_quad.f90 -o obj/lapack_quad.o > build.log 2>&1
for m in $MODS; do gfortran $F -c src/$m.f90 -o obj/$m.o >> build.log 2>&1; done
gfortran -fopenmp -o prims_f_quad $(for m in $MODS; do echo obj/$m.o; done) obj/lapack_quad.o >> build.log 2>&1
sha256sum prims_f_quad
