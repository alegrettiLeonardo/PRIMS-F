#!/bin/bash
# R27.6 queue (replaces the rest of q8 after the event-file fix of skh_record; final binary = build_k rebuilt):
# waits for the running M_T3C11_A2 window, then MONOTONE T3C05 again (with event rows), bitwise regression of the
# final code, r274_d vs i, BARNEA1991 replays with the default closure, MONOTONE on the BDF2 window.
exec < /dev/null
T=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
. $T/env276.sh
O=$Q/logs/q8.log
until [ -f $Q/runs/M_T3C11_A2/run_status.txt ] && ! pgrep -f '^[^ ]*bin/prims_f' > /dev/null; do sleep 20; done
echo "$(date +%T) M_T3C11_A2: $(grep -E '^status=|reached_time_s|stratified_complex' $Q/runs/M_T3C11_A2/run_status.txt | tr '\n' ' ')" >> $O
export BIN=$RES/bin/prims_f_r276_k
echo "$(date +%T) q9 BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16)" >> $O
SK="stratified_stability='BARNEA1991'"
MO="interfacial_velocity_transition='MONOTONE'"
run() { wait_launch || { echo "$(date +%T) $2 refused: $(may_launch)" >> $O; return; }; WALL=${WALL:-3600} bash $T/rerun276.sh "$@"; echo "$(date +%T) $2: $(grep -E '^status=|reached_time_s|stratified_complex' $Q/runs/$2/run_status.txt | tr '\n' ' ')" >> $O; }
run $RES/r275/runs/X_T3C05_IM M2_T3C05_IM "$SK" "$MO"
run $RES/r275/runs/X_T3C05_IM K_T3C05_IM "$SK"
bash $T/qreg276.sh $RES/bin/prims_f_r276_k k
echo "$(date +%T) qreg k done" >> $O
bash $T/qreg276.sh $RES/bin/prims_f_r274_d d274 r274/runs/X_T3C05_GFH:QR_d274_GFH_T3C05
a=$Q/runs/QR_d274_GFH_T3C05; b=$Q/runs/QR_i_GFH_T3C05; bad=""
for f in $(cd $a && ls *.csv *.dat); do cmp -s $a/$f $b/$f || bad="$bad $f"; done
echo "$(date +%T) prims_f_r274_d (1adae47) vs prims_f_r275_i (f6309fa) on GFH_T3C05: ${bad:-ALL CSV/DAT IDENTICAL}" >> $Q/logs/q7.log
date > $Q/logs/q7.DONE
export BIN=$RES/bin/prims_f_r276_k
run $RES/r275/runs/A2_T3C11 K_T3C11_A2 "$SK"
run $RES/r275/runs/X_T3C05_H2M K_T3C05_H2M_IN "$SK" "$IN"
run $RES/r275/runs/X_T3C05_H2M M_T3C05_H2M "$SK" "$MO"
date > $Q/logs/q8.DONE
