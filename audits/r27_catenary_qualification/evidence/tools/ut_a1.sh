#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; UT=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/p2/ut; cd $W
FL="-std=f2018 -O0 -g3 -Wall -Wextra -fimplicit-none -ffree-line-length-none -fopenmp -fcheck=all -fbacktrace -ffpe-trap=invalid,zero,overflow -finit-real=snan -finit-integer=-999 -J$UT -I$UT"
for f in ${MODS:-}; do gfortran $FL -c scr/$f.f90 -o $UT/$f.o || exit 1; done
t=${T:-test_recovery_bracket}
gfortran $FL tests/$t.f90 $(ls $UT/*.o | grep -v '/test_') -o $UT/$t -llapack -lblas 2>&1 | grep -A5 Error
(cd $UT && timeout 1200 ./$t 2>&1 | grep -v '^#' | head -${HEADN:-20})
