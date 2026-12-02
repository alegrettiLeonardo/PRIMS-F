#!/bin/bash
# usage: ut.sh TESTNAME [args...]  -> compiles WORKING TREE sources + tests/TESTNAME.f90 with debug checks and runs it
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r272
cd $W
grep -q "'test_gas_limit_closure'" scripts/run_unit_tests.py || sed -i "s/'test_bendiksen_variants'/'test_bendiksen_variants', 'test_gas_limit_closure'/" scripts/run_unit_tests.py
grep -c "test_gas_limit_closure" scripts/run_unit_tests.py
T=$Q/ut/$1; rm -rf $T; mkdir -p $T
SRC="mod_kinds mod_rootfinding mod_void_helpers module_flow_regime module_config module_lapack_small module_chexal_1992 module_closure_law module_find module_catenary module_steady_state module_jacobian module_matrix_roe module_roe_solver module_feed_contracts module_boundary_trace module_boundary_conditions module_solver_utils module_time_step module_active_set module_single_phase module_simulate_pipe_riser"
F="-O0 -g -fcheck=all -fbacktrace -ffpe-trap=invalid,zero,overflow -finit-real=snan -finit-integer=-999 -ffree-line-length-none -fimplicit-none -std=f2018 -fopenmp -J$T -I$T"
files=""; for s in $SRC; do files="$files scr/$s.f90"; done
nice -n 5 gfortran $F $files tests/$1.f90 -o $T/$1 -llapack -lblas > $T/build.log 2>&1 || { grep -i -B2 -A3 "error" $T/build.log | head -30; exit 1; }
shift; cd $T && ./$(basename $T) "$@" > run.log 2>&1; echo "rc=$?"; grep -v "^ *$" run.log | tail -25 | cut -c1-200
