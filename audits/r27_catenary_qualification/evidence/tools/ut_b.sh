#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; UT=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/p1/ut
FL="-std=f2018 -O0 -g3 -Wall -Wextra -fimplicit-none -ffree-line-length-none -fopenmp -fcheck=all -fbacktrace -ffpe-trap=invalid,zero,overflow -finit-real=snan -finit-integer=-999 -J$UT -I$UT"
cd $W
gfortran $FL tests/test_junction_seal_flux_scale.f90 $(ls $UT/*.o | grep -v test_) -o $UT/test_junction_seal_flux_scale -llapack -lblas 2>&1 | grep -i error
(cd $UT && timeout 900 ./test_junction_seal_flux_scale) 2>&1 | tail -12
