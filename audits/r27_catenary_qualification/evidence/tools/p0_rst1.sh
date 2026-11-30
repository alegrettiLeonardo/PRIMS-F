#!/bin/bash
# R27 P0.2 step 1: reproduce the non-deterministic restart_step0.dat (two identical runs, release binary)
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
src=$RES/runs/R0_N51_dt0.125_T20
for id in RST0_A RST0_B; do
  rm -rf $Q/runs/$id $Q/decks/$id.*
  WALL=600 bash $Q/rerun27.sh $src $id "time_dim=2.0" "restart_write='ALL'" "checkpoint_interval_s=0.5" ; echo "$id rc=$?"
done
ls $Q/runs/RST0_A | head -40
for f in $(cd $Q/runs/RST0_A && ls restart*.dat); do
  n=$(cmp -l $Q/runs/RST0_A/$f $Q/runs/RST0_B/$f 2>/dev/null | wc -l); echo "$f size $(stat -c %s $Q/runs/RST0_A/$f) differing_bytes $n"
done
cmp -l $Q/runs/RST0_A/restart_step0.dat $Q/runs/RST0_B/restart_step0.dat | awk '{print $1}' | tr '\n' ' ' | head -c 2000; echo
tail -5 $Q/logs/RST0_A.log
