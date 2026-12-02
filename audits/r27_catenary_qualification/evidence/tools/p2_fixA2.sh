#!/bin/bash
# R27 P2.3/P2.5: family-A fixtures (R26 LINEAR reruns, restart at the last accepted state) with r27e:
# LINEAR + recovery_root_test BRACKET (+ ACOUSTIC seal scale), +30 s, domain monitor WARN
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
(cd $W && make -s > $Q/p2/build_r27e.log 2>&1) && cp $W/bin/prims_f $RES/bin/prims_f_r27e && echo "built r27e $(sha256sum $RES/bin/prims_f_r27e | cut -c1-64)"
export BIN27=$RES/bin/prims_f_r27e
for c in ${CASES:-T3C11 T3C05 T3C06 T4C01 T3C08 T3C12 T4C05}; do
  src=$RES/r26/runs/M26L_$c; t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt)
  cp $src/restart.dat $Q/decks/FA_$c.restart_source.dat
  for mode in RESIDUAL BRACKET; do
    id=FA2_${c}_$mode; rm -rf $Q/runs/$id $Q/decks/$id.*
    WALL=3600 bash $Q/rerun27.sh $src $id "restart_file='$Q/decks/FA_$c.restart_source.dat'" "initial_u_file=''" \
      "time_dim=$(awk -v t=$t0 'BEGIN{print t+30}')" "recovery_root_test='$mode'" "junction_seal_flux_scale='ACOUSTIC'" "domain_monitor='WARN'"
    echo "$c t0=$t0 $mode: $(grep -E '^status=|reached_time_s|termination_reason|last_rejection_status|domain_event_starts' $Q/runs/$id/run_status.txt | tr '\n' ' ' | sed 's/  */ /g')"
  done
done
