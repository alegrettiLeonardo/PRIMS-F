#!/bin/bash
# R27 P4.5: run-time domain monitor tests (r27c)
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; O=$Q/p4; mkdir -p $O
export BIN27=$RES/bin/prims_f_r27c
one() { # id src restart_source extra-time overrides...
  local id=$1 src=$2 rs=$3 dtt=$4; shift 4
  rm -rf $Q/runs/$id $Q/decks/$id.*
  local t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt)
  if [ -n "$rs" ]; then
    WALL=1800 bash $Q/rerun27.sh $src $id "restart_file='$rs'" "initial_u_file=''" "time_dim=$(awk -v t=$t0 -v d=$dtt 'BEGIN{print t+d}')" "$@"
  else
    WALL=7200 bash $Q/rerun27.sh $src $id "$@"
  fi
  echo "$id: $(grep -E '^status=|reached_time_s|termination_reason|domain_event' $Q/runs/$id/run_status.txt | tr '\n' ' ')"
  cat $Q/runs/$id/domain_events.csv 2>/dev/null | head -12
}
cp $RES/r26/runs/M26_T3C11/restart.dat $Q/decks/FA0_T3C11.restart_source.dat
one DM_T3C11_WARN $RES/r26/runs/M26_T3C11 $Q/decks/FA0_T3C11.restart_source.dat 5 "domain_monitor='WARN'"
one DM_T3C11_STOP $RES/r26/runs/M26_T3C11 $Q/decks/FA0_T3C11.restart_source.dat 5 "domain_monitor='STOP'"
one DM_T4C06_WARN $RES/r26/runs/M26_T4C06 $Q/decks/FB_T4C06.restart_source.dat 5 "domain_monitor='WARN'" "junction_seal_flux_scale='ACOUSTIC'"
one DM_T3C02_WARN $RES/r26/runs/M26_T3C02 "" 0 "domain_monitor='WARN'" "time_dim=200.0"
# default byte-identical spot check: r27c (monitor OFF) vs r26_final on the R0 reference deck (20 s)
for b in r26_final r27c; do
  rm -rf $Q/runs/DEF_$b $Q/decks/DEF_$b.*; BIN27=$RES/bin/prims_f_$b WALL=1800 bash $Q/rerun27.sh $RES/runs/R0_N51_dt0.125_T20 DEF_$b > /dev/null 2>&1
done
for f in monitor.csv fields.csv conservation.csv junction_transmission.csv; do cmp -s $Q/runs/DEF_r26_final/$f $Q/runs/DEF_r27c/$f && echo "DEFAULT identical $f" || echo "DEFAULT DIFF $f"; done
ls $Q/runs/DEF_r27c/domain_events.csv 2>/dev/null && echo "UNEXPECTED domain_events.csv with monitor OFF" || echo "no domain_events.csv with monitor OFF"
diff <(grep -v -E 'seconds|cpu|wall' $Q/runs/DEF_r26_final/run_status.txt) <(grep -v -E 'seconds|cpu|wall' $Q/runs/DEF_r27c/run_status.txt) > /dev/null && echo "DEFAULT identical run_status (timings excluded)" || echo "DEFAULT DIFF run_status"
