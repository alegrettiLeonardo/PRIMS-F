#!/bin/bash
# R27 P1.5: family-B fixtures (restart at the last accepted state) with r27b, FLUX (default) vs ACOUSTIC, +20 s
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
for c in ${CASES:-T3C04 T4C09 T3C03 T4C02 T4C04 T4C06}; do
  src=$RES/r26/runs/M26_$c; t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt)
  for sc in FLUX ACOUSTIC; do
    id=FB1_${c}_$sc; rm -rf $Q/runs/$id $Q/decks/$id.*
    BIN27=$RES/bin/prims_f_r27b WALL=1800 bash $Q/rerun27.sh $src $id "restart_file='$Q/decks/FB_$c.restart_source.dat'" "initial_u_file=''" \
      "time_dim=$(awk -v t=$t0 'BEGIN{print t+20}')" "junction_seal_flux_scale='$sc'"
    echo "$c t0=$t0 $sc: $(grep -E '^status=|reached_time_s|termination_reason' $Q/runs/$id/run_status.txt | tr '\n' ' ')"
  done
done
