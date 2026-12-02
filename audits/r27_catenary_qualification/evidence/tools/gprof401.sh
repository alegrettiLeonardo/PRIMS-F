#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; O=$Q/p3prof; B=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r27_prof
cp $Q/runs/gmon.out $O/PROF_P3S_M401.gmon.out
gprof -b -p $B $O/PROF_P3S_M401.gmon.out 2>/dev/null | head -22 > $O/PROF_P3S_M401.gprof_flat.txt
cut -c1-130 $O/PROF_P3S_M401.gprof_flat.txt
gprof -b -p $B $O/PROF_P3S_M401.gmon.out 2>/dev/null | grep -E 'dgeev_3x3|t1s_|face_pair' | head -8 | cut -c1-130
