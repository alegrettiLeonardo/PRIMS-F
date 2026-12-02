#!/bin/bash
# R27 P0.2 (final, with bdf_reason): P0-only binaries rebuilt; contract D1-D6 for the NEW binary, BE and BDF2
# (OLD results: p0_restart_final/old_BE, old_BDF2 of the previous pass, unchanged binaries)
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
D=$W/validation/diagnostics/ss1_mesh_20261123/baselines
O=$Q/p0_restart_final2; rm -rf $O; mkdir -p $O
exec > >(tee -a $O/driver.log) 2>&1
date -Is
T=$Q/build_p0only2; rm -rf $T; mkdir -p $T; (cd $W && git archive df7f201 scr Makefile | tar -x -C $T)
python3 $S/make_p0src.py $T/scr/module_simulate_pipe_riser.f90 $W/scr/module_simulate_pipe_riser.f90 $O/module_simulate_pipe_riser.P0.f90
cp $O/module_simulate_pipe_riser.P0.f90 $T/scr/module_simulate_pipe_riser.f90
diff <(cd $W && git show df7f201:scr/module_simulate_pipe_riser.f90) $T/scr/module_simulate_pipe_riser.f90 > $O/P0.diff; echo "P0 diff lines: $(wc -l < $O/P0.diff)"
BF='-std=f2018 -Wall -Wextra -Wno-unused-parameter -Wno-unused-dummy-argument -fimplicit-none -ffree-line-length-none -fopenmp -Wa,--noexecstack'
(cd $T && make -s > build_rel.log 2>&1) && cp $T/bin/prims_f $RES/bin/prims_f_r27p0b && echo "built r27p0b $(sha256sum $RES/bin/prims_f_r27p0b | cut -c1-64)"
for v in A B; do
  if [ $v = A ]; then fl="-finit-real=snan -finit-integer=-999 -finit-logical=true -finit-character=88"; else fl="-finit-real=zero -finit-integer=0 -finit-logical=false -finit-character=32"; fi
  (cd $T && make -s all DIR_OBJ=tmp/i$v EXE=bin/i$v FFLAGS="$BF -Jtmp/i$v -Itmp/i$v -Iscr -O2 $fl" > build_$v.log 2>&1) && cp $T/bin/i$v $RES/bin/prims_f_r27p0b_init$v && echo "built r27p0b_init$v"
done
(cd $T && make -s check_all > build_check.log 2>&1) && cp $T/bin/prims_f_check_all $RES/bin/prims_f_r27p0b_check_all && echo "built r27p0b_check_all"
for sch in BDF2 BE; do
  echo "=== NEW r27p0b $sch"
  BIN=$RES/bin/prims_f_r27p0b BIN_INITA=$RES/bin/prims_f_r27p0b_initA BIN_INITB=$RES/bin/prims_f_r27p0b_initB BIN_DEBUG=$RES/bin/prims_f_r27p0b_check_all \
    bash $D/check_restart_determinism.sh $O/new_$sch $sch
done
date -Is
