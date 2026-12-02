#!/bin/bash
# usage: build.sh TAG  -> copies the WORKING TREE scr/ + Makefile to $Q/build_TAG, builds release (+ check_all if CHECK=1)
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272
T=$Q/build_$1; rm -rf $T; mkdir -p $T; cp -r $W/scr $W/Makefile $T/
cd $T && nice -n 5 make -s > build.log 2>&1; rc=$?
grep -i -E "error|warning: .*(uninitialized|unused variable)" build.log | grep -v "^ *$" | head -20
echo "release rc=$rc"; [ $rc = 0 ] && cp $T/bin/prims_f $RES/bin/prims_f_r272_$1 && sha256sum $RES/bin/prims_f_r272_$1 | cut -c1-16
if [ "${CHECK:-0}" = 1 ]; then nice -n 5 make -s check_all > build_check.log 2>&1; echo "check_all rc=$?"; cp $T/bin/prims_f_check_all $RES/bin/prims_f_r272_$1_check_all 2>/dev/null; fi
