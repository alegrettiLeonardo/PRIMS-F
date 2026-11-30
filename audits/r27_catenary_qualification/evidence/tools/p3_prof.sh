#!/bin/bash
# R27 P3.6: profile before optimising (gprof). Same source as the campaign binary r27e (working tree at build time),
# -O2 -pg; short windows of the R26 convergence decks: N101 and N401 BDF2/MUSCL (restart-free: from t = 0)
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; O=$Q/p3prof; mkdir -p $O
T=$Q/build_prof; rm -rf $T; mkdir -p $T; cp -r $W/scr $W/Makefile $T/
BF='-std=f2018 -Wall -Wextra -Wno-unused-parameter -Wno-unused-dummy-argument -fimplicit-none -ffree-line-length-none -fopenmp -Wa,--noexecstack'
(cd $T && make -s all FFLAGS="$BF -Jtmp/release -Itmp/release -Iscr -O2 -pg" LDFLAGS="-fopenmp -Wl,-z,noexecstack -pg" > build.log 2>&1) && cp $T/bin/prims_f $RES/bin/prims_f_r27_prof && echo built
for spec in "P3T_M101_dt03 10" "P3S_M401 2"; do
  set -- $spec; src=$RES/r26/runs/$1; id=PROF_$1; rm -rf $Q/runs/$id $Q/decks/$id.*
  /usr/bin/time -v -o $O/$id.time env BIN27=$RES/bin/prims_f_r27_prof WALL=7200 bash $Q/rerun27.sh $src $id "time_dim=$2"
  echo "$id: $(grep -E '^status=|reached_time_s|cpu_seconds|accepted_steps|newton_iterations_total|junction_face_cpu_s' $Q/runs/$id/run_status.txt | tr '\n' ' ' | tr -s ' ')"
  grep -E 'Maximum resident|Elapsed' $O/$id.time
  g=$(ls -t $Q/runs/$id/gmon.out $Q/gmon.out $RES/gmon.out ~/gmon.out 2>/dev/null | head -1)
  [ -n "$g" ] && gprof -b -p $RES/bin/prims_f_r27_prof $g 2>/dev/null | head -32 > $O/$id.gprof_flat.txt && mv $g $O/$id.gmon.out
  head -32 $O/$id.gprof_flat.txt
done
