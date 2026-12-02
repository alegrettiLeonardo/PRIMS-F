#!/bin/bash
# R27 P0.2 step 3: builds (release r27a, check_all debug, fill-pattern A/B) and the determinism contract, old vs new
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
D=$W/validation/diagnostics/ss1_mesh_20261123/baselines
O=$Q/p0_restart; mkdir -p $O
exec > >(tee -a $O/driver.log) 2>&1
cd $W; git diff --stat; git diff | grep -c $'\r' | sed 's/^/CR in diff: /'
chmod +x $D/check_restart_determinism.sh
BF='-std=f2018 -Wall -Wextra -Wno-unused-parameter -Wno-unused-dummy-argument -fimplicit-none -ffree-line-length-none -fopenmp -Wa,--noexecstack'
mk() { # name objdir extraflags
  local n=$1 od=$2; shift 2
  (cd $W && make -s all DIR_OBJ=$od EXE=bin/$n FFLAGS="$BF -J$od -I$od -Iscr -O2 $*" > $O/build_$n.log 2>&1) && cp $W/bin/$n $RES/bin/prims_f_r27_$n && echo "built $n $(sha256sum $RES/bin/prims_f_r27_$n | cut -c1-16)"; }
(cd $W && make -s > $O/build_rel.log 2>&1) && cp $W/bin/prims_f $RES/bin/prims_f_r27a && echo "built r27a $(sha256sum $RES/bin/prims_f_r27a | cut -c1-64)"
mk initA tmp/initA -finit-real=snan -finit-integer=-999 -finit-logical=true -finit-character=88
mk initB tmp/initB -finit-real=zero -finit-integer=0 -finit-logical=false -finit-character=32
(cd $W && make -s check_all > $O/build_check.log 2>&1) && cp $W/bin/prims_f_check_all $RES/bin/prims_f_r27_check_all && echo "built check_all"
# old binary (R26 final) without fill-pattern builds: D1-D4 only, to document the defect
for sch in BE BDF2; do
  echo "=== OLD r26_final $sch"; BIN=$RES/bin/prims_f_r26_final $D/check_restart_determinism.sh $O/old_$sch $sch
done
for sch in BE BDF2; do
  echo "=== NEW r27a $sch"
  BIN=$RES/bin/prims_f_r27a BIN_INITA=$RES/bin/prims_f_r27_initA BIN_INITB=$RES/bin/prims_f_r27_initB BIN_DEBUG=$RES/bin/prims_f_r27_check_all \
    $D/check_restart_determinism.sh $O/new_$sch $sch
done
# old-binary fill-pattern builds (to show D5 detects the defect): build from the HEAD source in a temp copy
T=$Q/build_old_init; rm -rf $T; mkdir -p $T; git -C $W show HEAD:scr/module_simulate_pipe_riser.f90 > /dev/null && (cd $W && git archive HEAD scr Makefile | tar -x -C $T)
for v in A B; do
  if [ $v = A ]; then fl="-finit-real=snan -finit-integer=-999 -finit-logical=true -finit-character=88"; else fl="-finit-real=zero -finit-integer=0 -finit-logical=false -finit-character=32"; fi
  (cd $T && make -s all DIR_OBJ=tmp/i$v EXE=bin/i$v FFLAGS="$BF -Jtmp/i$v -Itmp/i$v -Iscr -O2 $fl" > build_$v.log 2>&1) && cp $T/bin/i$v $RES/bin/prims_f_r26_init$v
done
echo "=== OLD fill-pattern D5 (BE)"; BIN=$RES/bin/prims_f_r26_final BIN_INITA=$RES/bin/prims_f_r26_initA BIN_INITB=$RES/bin/prims_f_r26_initB TEND=4.0 \
  $D/check_restart_determinism.sh $O/oldinit_BE BE 2>&1 | grep D5
date -Is
