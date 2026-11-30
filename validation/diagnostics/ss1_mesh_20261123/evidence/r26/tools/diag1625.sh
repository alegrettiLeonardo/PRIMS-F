#!/bin/bash
# R26 P2.1: isolate the fatal 1625 of the 3625/9625 failure. Diagnostic COPY of the HEAD sources (worktree untouched):
# every assignment of 1625 prints 'DIAG1625 L<line of the original source>' (+ inner code) on stderr. Then rerun the
# R23 P11V_FEE_SGR restart (66.5668 s, WAVE bound) that dies with 9625 = 8000 + 1625.
set -u; exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; T=$Q/build_diag1625
rm -rf $T; mkdir -p $T; git -C $W archive HEAD scr Makefile | tar -x -C $T
f=$T/scr/module_simulate_pipe_riser.f90
awk '{
  line=$0
  if (line ~ /istat=merge\(1620,1625,code==-7\)/) { sub(/istat=merge\(1620,1625,code==-7\)/, "istat=merge(1620,1625,code==-7);if(istat==1625)write(0,\"(a,i0)\")\"DIAG1625 L" NR " code=\",code", line) }
  else if (line ~ /sjac_stat=merge\(0,1625,all\(ieee_is_finite\(sjac\)\)\)/) { sub(/sjac_stat=merge\(0,1625,all\(ieee_is_finite\(sjac\)\)\)/, "sjac_stat=merge(0,1625,all(ieee_is_finite(sjac)));if(sjac_stat==1625)write(0,\"(a)\")\"DIAG1625 L" NR "\"", line) }
  else if (line ~ /istat=1625/ && line !~ /!!/) { sub(/istat=1625/, "istat=1625;write(0,\"(a)\")\"DIAG1625 L" NR "\"", line) }
  else if (line ~ /sjac_stat=1625/) { sub(/sjac_stat=1625/, "sjac_stat=1625;write(0,\"(a)\")\"DIAG1625 L" NR "\"", line) }
  print line }' $f > $f.new && mv $f.new $f
grep -c DIAG1625 $f; grep -n 'DIAG1625' $f | cut -c1-140 | head -30
cd $T && make -s 2>&1 | grep -i -E 'error' | head -20; ls -la $T/bin/prims_f && sha256sum $T/bin/prims_f
cp $T/bin/prims_f $RES/bin/prims_f_r26_diag1625
R3=$RES/r23/runs
BIN26=$RES/bin/prims_f_r26_diag1625 bash $Q/slot26.sh LIGHT 20 bash $Q/rerun26.sh $R3/P11V_FEE_SGR D1625_WAVE time_dim=67.0 "restart_file='$R3/P11V_FEE_SGR/restart.dat'" "initial_u_file=''"
grep -a -E '^(termination_reason|reached_time_s)' $Q/runs/D1625_WAVE/run_status.txt
tr -d '\0' < $Q/runs/D1625_WAVE.stdout | grep -a -c DIAG1625
tr -d '\0' < $Q/runs/D1625_WAVE.stdout | grep -a DIAG1625 | sort | uniq -c | sort -rn | head -12
echo "-- last 12 diagnostic/terminal lines"; tr -d '\0' < $Q/runs/D1625_WAVE.stdout | grep -a -E 'DIAG1625|status|ERROR|t\(s\)' | tail -12
