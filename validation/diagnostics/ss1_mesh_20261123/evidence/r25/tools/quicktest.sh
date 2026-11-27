#!/bin/bash
# quick debug build of one equipment test: usage quicktest.sh TEST_NAME
set -u; exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; T=$1; B=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25/qt_$T
mkdir -p $B; cd $B
F="-O0 -g -fcheck=all -ffpe-trap=invalid,zero,overflow -fbacktrace -Wall -Wno-unused-dummy-argument -std=f2018"
for s in mod_kinds module_config module_feed_contracts; do gfortran $F -c $W/scr/$s.f90 2>&1 | grep -E 'Error|error|Warning: Unused|uninitialized' ; done
gfortran $F $W/tests/$T.f90 mod_kinds.o module_config.o module_feed_contracts.o -o $T 2>&1 | grep -E -A3 'Error|error'
timeout 600 ./$T; echo "rc=$?"
