#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; O=$Q/p3prof; B=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r27_prof
cp $Q/runs/gmon.out $O/PROF_P3T_M101_dt03.gmon.out
gprof -b -p $B $O/PROF_P3T_M101_dt03.gmon.out 2>/dev/null | head -30 > $O/PROF_P3T_M101_dt03.gprof_flat.txt
gprof -b -q $B $O/PROF_P3T_M101_dt03.gmon.out 2>/dev/null | grep -E '^\[[0-9]+\]' | head -25 > $O/PROF_P3T_M101_dt03.gprof_callgraph_top.txt
cat $O/PROF_P3T_M101_dt03.gprof_flat.txt | cut -c1-150
echo ==; cat $O/PROF_P3T_M101_dt03.gprof_callgraph_top.txt | cut -c1-150
