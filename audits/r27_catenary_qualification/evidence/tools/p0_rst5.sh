#!/bin/bash
# R27 P0.2 (final): P0-only binaries (HEAD df7f201 + the three P0.2 edits) and the determinism contract, OLD vs NEW
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
D=$W/validation/diagnostics/ss1_mesh_20261123/baselines
O=$Q/p0_restart_final; rm -rf $O; mkdir -p $O
exec > >(tee -a $O/driver.log) 2>&1
date -Is
T=$Q/build_p0only; rm -rf $T; mkdir -p $T; (cd $W && git archive df7f201 scr Makefile | tar -x -C $T)
python3 $S/make_p0src.py $T/scr/module_simulate_pipe_riser.f90 $W/scr/module_simulate_pipe_riser.f90 $O/module_simulate_pipe_riser.P0.f90
cp $O/module_simulate_pipe_riser.P0.f90 $T/scr/module_simulate_pipe_riser.f90
diff <(cd $W && git show df7f201:scr/module_simulate_pipe_riser.f90) $T/scr/module_simulate_pipe_riser.f90 > $O/P0.diff; echo "P0 diff lines: $(wc -l < $O/P0.diff)"
BF='-std=f2018 -Wall -Wextra -Wno-unused-parameter -Wno-unused-dummy-argument -fimplicit-none -ffree-line-length-none -fopenmp -Wa,--noexecstack'
(cd $T && make -s > build_rel.log 2>&1) && cp $T/bin/prims_f $RES/bin/prims_f_r27p0 && echo "built r27p0 $(sha256sum $RES/bin/prims_f_r27p0 | cut -c1-64)"
for v in A B; do
  if [ $v = A ]; then fl="-finit-real=snan -finit-integer=-999 -finit-logical=true -finit-character=88"; else fl="-finit-real=zero -finit-integer=0 -finit-logical=false -finit-character=32"; fi
  (cd $T && make -s all DIR_OBJ=tmp/i$v EXE=bin/i$v FFLAGS="$BF -Jtmp/i$v -Itmp/i$v -Iscr -O2 $fl" > build_$v.log 2>&1) && cp $T/bin/i$v $RES/bin/prims_f_r27p0_init$v && echo "built r27p0_init$v"
done
(cd $T && make -s check_all > build_check.log 2>&1) && cp $T/bin/prims_f_check_all $RES/bin/prims_f_r27p0_check_all && echo "built r27p0_check_all"
ls -la $RES/bin/prims_f_r26_initA $RES/bin/prims_f_r26_initB | awk '{print $5, $9}'
for sch in BE BDF2; do
  echo "=== OLD r26_final $sch"
  BIN=$RES/bin/prims_f_r26_final BIN_INITA=$RES/bin/prims_f_r26_initA BIN_INITB=$RES/bin/prims_f_r26_initB bash $D/check_restart_determinism.sh $O/old_$sch $sch
  echo "=== NEW r27p0 $sch"
  BIN=$RES/bin/prims_f_r27p0 BIN_INITA=$RES/bin/prims_f_r27p0_initA BIN_INITB=$RES/bin/prims_f_r27p0_initB BIN_DEBUG=$RES/bin/prims_f_r27p0_check_all \
    bash $D/check_restart_determinism.sh $O/new_$sch $sch
done
date -Is
