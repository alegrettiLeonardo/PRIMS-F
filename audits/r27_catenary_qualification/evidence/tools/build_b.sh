#!/bin/bash
# R27 P1.5: build r27b (family-B option) + run the new unit test (debug flags) + the junction_seal suite subset
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
cd $W
git diff --stat; echo "CR: $(git diff | grep -c $'\r')"
make -s > $Q/p1/build_r27b.log 2>&1; echo "release build rc=$?"; grep -i -E "error" $Q/p1/build_r27b.log | head
cp bin/prims_f $RES/bin/prims_f_r27b; sha256sum $RES/bin/prims_f_r27b
# unit test against debug objects (check_all flags)
UT=$Q/p1/ut; rm -rf $UT; mkdir -p $UT
FL="-std=f2018 -O0 -g3 -Wall -Wextra -fimplicit-none -ffree-line-length-none -fopenmp -fcheck=all -fbacktrace -ffpe-trap=invalid,zero,overflow -finit-real=snan -finit-integer=-999 -J$UT -I$UT"
SRC=$(grep -A30 '^SRC :=' Makefile | grep -o 'mod[a-z_0-9]*\.f90\|module_[a-z_0-9]*\.f90' | sed 's#^#scr/#')
for f in $SRC; do gfortran $FL -c $f -o $UT/$(basename $f .f90).o 2>> $UT/build.log || { echo "compile fail $f"; tail -5 $UT/build.log; exit 1; }; done
gfortran $FL tests/test_junction_seal_flux_scale.f90 $UT/*.o -o $UT/test_junction_seal_flux_scale -llapack -lblas 2>> $UT/build.log || { echo "test compile fail"; tail -20 $UT/build.log; exit 1; }
(cd $UT && timeout 900 ./test_junction_seal_flux_scale) 2>&1 | tail -15
for t in test_junction_seal test_front_subcell test_junction_t1; do
  gfortran $FL tests/$t.f90 $UT/*.o -o $UT/$t -llapack -lblas 2>> $UT/build.log && (cd $UT && timeout 900 ./$t 2>&1 | tail -1)
done
