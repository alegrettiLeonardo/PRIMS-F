#!/bin/bash
# build current worktree (release r27d) + debug objects, run the new family-A recovery test and related suites
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
cd $W; echo "CR: $(git diff | grep -c $'\r')"
make -s > $Q/p2/build_r27d.log 2>&1; echo "release build rc=$?"; grep -B2 -A4 ' Error' $Q/p2/build_r27d.log | head -20
cp bin/prims_f $RES/bin/prims_f_r27d; sha256sum $RES/bin/prims_f_r27d | cut -c1-64
UT=$Q/p2/ut; rm -rf $UT; mkdir -p $UT
FL="-std=f2018 -O0 -g3 -Wall -Wextra -fimplicit-none -ffree-line-length-none -fopenmp -fcheck=all -fbacktrace -ffpe-trap=invalid,zero,overflow -finit-real=snan -finit-integer=-999 -J$UT -I$UT"
SRC=$(grep -A30 '^SRC :=' Makefile | grep -o 'mod[a-z_0-9]*\.f90\|module_[a-z_0-9]*\.f90' | sed 's#^#scr/#')
for f in $SRC; do gfortran $FL -c $f -o $UT/$(basename $f .f90).o 2>> $UT/build.log || { echo "compile fail $f"; grep -A3 Error $UT/build.log | head; exit 1; }; done
for t in test_recovery_bracket test_bendiksen_transition test_junction_seal_flux_scale test_primitives_numerics test_closure_physics; do
  gfortran $FL tests/$t.f90 $(ls $UT/*.o | grep -v '/test_') -o $UT/$t -llapack -lblas 2>> $UT/build.log || { echo "test compile fail $t"; grep -B2 -A6 Error $UT/build.log | tail -20; continue; }
  echo "== $t"; (cd $UT && timeout 1200 ./$t 2>&1 | tail -${TAILN:-12})
done
