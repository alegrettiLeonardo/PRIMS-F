#!/bin/bash
# R26: (1) quick debug compile + run of test_bendiksen_transition; (2) release build -> RES/bin/prims_f_r26<TAG>
set -u; exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; tag=${1:-a}
T=/tmp/r26_quicktest; rm -rf $T; mkdir -p $T; cd $W
F="-std=f2018 -O0 -g -fimplicit-none -ffree-line-length-none -fcheck=all -ffpe-trap=invalid,zero,overflow -J$T -I$T"
for m in mod_kinds mod_rootfinding mod_void_helpers module_chexal_1992 module_closure_law; do
  gfortran $F -c scr/$m.f90 -o $T/$m.o 2>&1 | grep -i -E 'error' | head -5
done
gfortran $F tests/test_bendiksen_transition.f90 $T/*.o -o $T/t 2>&1 | grep -i -E 'error' -A3 | head -20
$T/t | tail -3
out=$RES/bin/prims_f_r26$tag; [ -e $out ] && { echo "exists: $out"; exit 1; }
make -s 2>&1 | grep -i -E 'error' | head -20; rc=${PIPESTATUS[0]}
[ "$rc" = 0 ] || { echo "make rc=$rc"; exit 2; }
cp bin/prims_f $out && sha256sum $out; git status --short | head
