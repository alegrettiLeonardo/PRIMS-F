#!/bin/bash
# R26 P2.1: second diagnostic copy: at t1s_solve2's first residual (original line 1969) print the failure record of
# t1s_res [stage, inner code, U2 of the state] and the inner codes of t1s_curvep/t1s_curvez failures.
set -u; exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; T=$Q/build_diag1625b
rm -rf $T; mkdir -p $T; git -C $W archive HEAD scr Makefile | tar -x -C $T
f=$T/scr/module_simulate_pipe_riser.f90
awk '{ line=$0
  if (NR==1969 && line ~ /if\(code\/=0\)return/) sub(/if\(code\/=0\)return/, "if(code/=0)then;write(0,\"(a,3es14.6)\")\"DIAG1625B t1s_res stage,code,U2=\",junction_seal_res_fail;return;endif", line)
  print line }' $f > $f.new && mv $f.new $f
sed -n 1969p $f | cut -c1-160
cd $T && make -s 2>&1 | grep -i -E ' error' | head; cp $T/bin/prims_f $RES/bin/prims_f_r26_diag1625b; sha256sum $RES/bin/prims_f_r26_diag1625b | cut -c1-16
R3=$RES/r23/runs
BIN26=$RES/bin/prims_f_r26_diag1625b bash $Q/priority26.sh 5 bash $Q/rerun26.sh $R3/P11V_FEE_SGR D1625B_WAVE time_dim=67.0 "restart_file='$R3/P11V_FEE_SGR/restart.dat'" "initial_u_file=''"
grep -a -E '^(termination_reason|reached_time_s|status)' $Q/runs/D1625B_WAVE/run_status.txt
tr -d '\0' < $Q/runs/D1625B_WAVE.stdout | grep -a 'DIAG1625B' | sort | uniq -c | head
