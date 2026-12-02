#!/bin/bash
# R27 P1.1/P1.2: deterministic fixtures of family B (restart from the last accepted state) + T1 inner-problem dumps
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
O=$Q/p1; mkdir -p $O
B=$Q/build_t1diag; rm -rf $B; mkdir -p $B; cp -r $W/scr $W/Makefile $B/
python3 $S/t1diag_patch.py $W/scr/module_simulate_pipe_riser.f90 $B/scr/module_simulate_pipe_riser.f90
(cd $B && make -s > build.log 2>&1); echo "build rc=$?"; grep -i error $B/build.log | head -5
cp $B/bin/prims_f $RES/bin/prims_f_r27_t1diag
for c in T3C04 T4C09 T3C03 T4C02 T4C04 T4C06; do
  src=$RES/r26/runs/M26_$c; [ -f $src/restart.dat ] || { echo "no restart for $c"; continue; }
  tail -c 8 $src/restart.dat | grep -q ENDPRIMS || { echo "bad restart $c"; continue; }
  cp $src/restart.dat $Q/decks/FB_$c.restart_source.dat
  for v in A B; do
    id=FB0_${c}_$v; rm -rf $Q/runs/$id $Q/decks/$id.*
    WALL=900 bash $Q/rerun27.sh $src $id "restart_file='$Q/decks/FB_$c.restart_source.dat'" "initial_u_file=''" "time_dim=$(awk -F= '/reached_time_s/{print $2+5}' $src/run_status.txt)"
    echo "$c $v: $(grep -E '^status=|reached_time_s|termination_reason' $Q/runs/$id/run_status.txt | tr '\n' ' ')"
  done
  d=$(cmp $Q/runs/FB0_${c}_A/run_status.txt $Q/runs/FB0_${c}_B/run_status.txt > /dev/null && echo same || echo differ); echo "  A/B run_status $d (timings included)"
  id=FBD_$c; rm -rf $Q/runs/$id $Q/decks/$id.*
  export PRIMS_T1_FAIL_OUT=$O/t1fail_$c
  BIN27=$RES/bin/prims_f_r27_t1diag WALL=1800 bash $Q/rerun27.sh $src $id "restart_file='$Q/decks/FB_$c.restart_source.dat'" "initial_u_file=''" "time_dim=$(awk -F= '/reached_time_s/{print $2+5}' $src/run_status.txt)"
  unset PRIMS_T1_FAIL_OUT
  echo "$c diag: $(grep -E '^status=|reached_time_s' $Q/runs/$id/run_status.txt | tr '\n' ' ') dumps: $(ls $O/t1fail_${c}_* 2>/dev/null | wc -l)"
  for f in $O/t1fail_${c}_*.txt; do [ -f $f ] && head -1 $f; done
done
