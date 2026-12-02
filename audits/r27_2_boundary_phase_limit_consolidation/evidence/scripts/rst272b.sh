#!/bin/bash
# R27.2 P4.3 (BDF2 part, corrected deck: SUBCELL needs bdf2_admissibility='HISTORY')
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272; QO=$RES/r27; O=$Q/logs/rst272.log
export G27=$Q/guard OMP_NUM_THREADS=1 RUNS272=$Q/runs BIN272=$RES/bin/prims_f_r272b
src=$RES/r26/runs/M26L_T4C05; fx=$QO/decks/FA_T4C05.restart_source.dat
CT="recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE' outlet_backflow='LIQUID_RESERVOIR'"
B2="time_scheme='BDF2' bdf2_admissibility='HISTORY'"
run() { id=$1; shift; rm -rf $Q/runs/$id $Q/decks/$id.*; WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $src $id "$@"; }
st() { grep -E '^status=|reached_time_s|restart_closure|backward_euler_steps|bdf2_steps' $Q/runs/$1/run_status.txt 2>/dev/null | tr '\n' ' ' | tr -s ' '; }
run RS_BC "restart_file='$fx'" "initial_u_file=''" time_dim=234.431 "restart_write='ALL'" checkpoint_interval_s=5.0 "restart_closure_change='REPLAY'" $V $CT $B2
echo "$(date +%T) C1 BDF2 REPLAY from the backward-Euler fixture: $(st RS_BC) | first steps (step,time,dt,newton): $(sed -n '2,3p' $Q/runs/RS_BC/steps.csv | cut -d, -f1-4 | tr '\n' ' ')" >> $O
last=$(tail -1 $Q/runs/RS_BC/steps.csv | cut -d, -f1); k=""; tk=""
while read s tm; do if [ -f $Q/runs/RS_BC/restart_step$s.dat ] && [ "$s" -lt "$last" ]; then k=$s; tk=$tm; break; fi; done < <(awk -F, 'NR>1&&$2+0>=180{print $1+0,$2}' $Q/runs/RS_BC/steps.csv)
run RS_BR "restart_file='$Q/runs/RS_BC/restart_step$k.dat'" "initial_u_file=''" time_dim=234.431 "restart_write='ALL'" checkpoint_interval_s=5.0 $V $CT $B2
bad=""
for f in monitor.csv fields.csv junction_transmission.csv; do
  a=$(awk -F, -v t=$tk 'NR>1&&$1+0>t+1e-12' $Q/runs/RS_BC/$f | sha256sum); b=$(awk 'NR>1' $Q/runs/RS_BR/$f 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"
done
cmp -s $Q/runs/RS_BC/checkpoint.dat $Q/runs/RS_BR/checkpoint.dat || bad="$bad checkpoint.dat"
if [ -z "$bad" ]; then r="PASS monitor, fields, junction and the final checkpoint bit for bit"; else r="FAIL differs in$bad"; fi
echo "$(date +%T) C2 BDF2 same closure, format 4, restart after step $k (t=$tk): $r [$(st RS_BR)]" >> $O
date > $Q/logs/rst272b.DONE
