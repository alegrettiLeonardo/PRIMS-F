#!/bin/bash
# R27 P2.2: family-A fixtures (LINEAR reruns of R26, restart at the last accepted state) + recovery-failure dumps
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
O=$Q/p2; mkdir -p $O
B=$Q/build_recdiag; rm -rf $B; mkdir -p $B; cp -r $W/scr $W/Makefile $B/
python3 $S/recdiag_patch.py $W/scr/module_find.f90 $B/scr/module_find.f90
(cd $B && make -s > build.log 2>&1); echo "build rc=$?"; grep -i ' error' $B/build.log | head
cp $B/bin/prims_f $RES/bin/prims_f_r27_recdiag
for c in ${CASES:-T3C11 T3C05 T3C06 T4C01}; do
  src=$RES/r26/runs/M26L_$c; t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt)
  cp $src/restart.dat $Q/decks/FA_$c.restart_source.dat
  id=FAD_$c; rm -rf $Q/runs/$id $Q/decks/$id.*
  export PRIMS_RECOVERY_FAIL_OUT=$O/recfail_$c
  BIN27=$RES/bin/prims_f_r27_recdiag WALL=1800 bash $Q/rerun27.sh $src $id "restart_file='$Q/decks/FA_$c.restart_source.dat'" "initial_u_file=''" \
    "time_dim=$(awk -v t=$t0 'BEGIN{print t+10}')"
  unset PRIMS_RECOVERY_FAIL_OUT
  echo "$c t0=$t0: $(grep -E '^status=|reached_time_s|termination_reason' $Q/runs/$id/run_status.txt | tr '\n' ' ') dumps $(ls $O/recfail_${c}_* 2>/dev/null | wc -l)"
done
