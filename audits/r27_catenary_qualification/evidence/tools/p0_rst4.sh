#!/bin/bash
# R27 P0.2: determinism contract, OLD (r26_final) vs NEW (r27a = R26 source + the two P0 fixes only, built 07:10)
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
D=$W/validation/diagnostics/ss1_mesh_20261123/baselines
O=$Q/p0_restart; mkdir -p $O
exec > >(tee -a $O/driver.log) 2>&1
date -Is; sha256sum $RES/bin/prims_f_r26_final $RES/bin/prims_f_r27a $RES/bin/prims_f_r27_initA $RES/bin/prims_f_r27_initB $RES/bin/prims_f_r27_check_all | cut -c1-24
BF='-std=f2018 -Wall -Wextra -Wno-unused-parameter -Wno-unused-dummy-argument -fimplicit-none -ffree-line-length-none -fopenmp -Wa,--noexecstack'
T=$Q/build_old_init; rm -rf $T; mkdir -p $T; (cd $W && git archive df7f201 scr Makefile | tar -x -C $T)
for v in A B; do
  if [ $v = A ]; then fl="-finit-real=snan -finit-integer=-999 -finit-logical=true -finit-character=88"; else fl="-finit-real=zero -finit-integer=0 -finit-logical=false -finit-character=32"; fi
  (cd $T && make -s all DIR_OBJ=tmp/i$v EXE=bin/i$v FFLAGS="$BF -Jtmp/i$v -Itmp/i$v -Iscr -O2 $fl" > build_$v.log 2>&1) && cp $T/bin/i$v $RES/bin/prims_f_r26_init$v && echo "built r26_init$v"
done
for sch in BE BDF2; do
  echo "=== OLD r26_final $sch"
  BIN=$RES/bin/prims_f_r26_final BIN_INITA=$RES/bin/prims_f_r26_initA BIN_INITB=$RES/bin/prims_f_r26_initB $D/check_restart_determinism.sh $O/old_$sch $sch
  echo "=== NEW r27a $sch"
  BIN=$RES/bin/prims_f_r27a BIN_INITA=$RES/bin/prims_f_r27_initA BIN_INITB=$RES/bin/prims_f_r27_initB BIN_DEBUG=$RES/bin/prims_f_r27_check_all \
    $D/check_restart_determinism.sh $O/new_$sch $sch
done
date -Is
