#!/bin/bash
# R27.2 P4.3: restart with the same closure (format 4, bitwise) and with a closure change (refused / declared REPLAY)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272; QO=$RES/r27; O=$Q/logs/rst272.log
export G27=$Q/guard OMP_NUM_THREADS=1 RUNS272=$Q/runs BIN272=$RES/bin/prims_f_r272b
src=$RES/r26/runs/M26L_T4C05; fx=$QO/decks/FA_T4C05.restart_source.dat
CT="recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE' outlet_backflow='LIQUID_RESERVOIR'"
run() { id=$1; shift; rm -rf $Q/runs/$id $Q/decks/$id.*; WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $src $id "$@"; }
st() { grep -E '^status=|reached_time_s|restart_closure' $Q/runs/$1/run_status.txt 2>/dev/null | tr '\n' ' ' | tr -s ' '; }
msg() { grep -h -i -E "error stop|restart_file|needs a gas limit" $Q/runs/$1.stdout $Q/logs/$1.log 2>/dev/null | head -2 | tr '\n' ' '; }
refused() { if [ -f $Q/runs/$1/run_status.txt ]; then echo "FAIL (accepted) $(st $1)"; else echo "PASS refused: $(msg $1)"; fi; }
cmpwin() { # cmpwin CONT REST K TK -> list of differing outputs
  local bad="" f a b
  for f in front.csv riser_front.csv gas_flux_limiter.csv conservation.csv boundary_conditions.csv momentum_ledger.csv; do
    [ -f $Q/runs/$1/$f ] || continue
    a=$(awk -F, -v k=$3 'NR>1&&$1+0>k' $Q/runs/$1/$f | sha256sum); b=$(awk 'NR>1' $Q/runs/$2/$f 2>/dev/null | sha256sum)
    [ "$a" = "$b" ] || bad="$bad $f"
  done
  for f in monitor.csv fields.csv junction_transmission.csv; do
    a=$(awk -F, -v t=$4 'NR>1&&$1+0>t+1e-12' $Q/runs/$1/$f | sha256sum); b=$(awk 'NR>1' $Q/runs/$2/$f 2>/dev/null | sha256sum)
    [ "$a" = "$b" ] || bad="$bad $f"
  done
  cmp -s $Q/runs/$1/checkpoint.dat $Q/runs/$2/checkpoint.dat || bad="$bad checkpoint.dat"
  echo "$bad"
}
pick() { # pick RUN -> "step time" of the first mid-run restart file with t >= 180
  local last s tm
  last=$(tail -1 $Q/runs/$1/steps.csv | cut -d, -f1)
  awk -F, 'NR>1&&$2+0>=180{print $1+0,$2}' $Q/runs/$1/steps.csv | while read s tm; do
    if [ -f $Q/runs/$1/restart_step$s.dat ] && [ "$s" -lt "$last" ]; then echo "$s $tm"; break; fi
  done
}
: > $O
# A. continuous variant run from the BBN fixture (declared replay), format-4 restart files every 5 s
run RS_C "restart_file='$fx'" "initial_u_file=''" time_dim=234.431 "restart_write='ALL'" checkpoint_interval_s=5.0 "restart_closure_change='REPLAY'" $V $CT
echo "$(date +%T) A0 continuous variant run (REPLAY from the BBN fixture): $(st RS_C)" >> $O
set -- $(pick RS_C); k=$1; tk=$2
echo "A0 restart file of step $k: format word $(od -A n -t d4 -j 8 -N 4 $Q/runs/RS_C/restart_step$k.dat | tr -d ' ')" >> $O
run RS_R "restart_file='$Q/runs/RS_C/restart_step$k.dat'" "initial_u_file=''" time_dim=234.431 "restart_write='ALL'" checkpoint_interval_s=5.0 $V $CT
bad=$(cmpwin RS_C RS_R $k $tk)
if [ -z "$bad" ]; then r="PASS 9 outputs and the final checkpoint bit for bit"; else r="FAIL differs in$bad"; fi
echo "$(date +%T) A1 same closure, format 4, restart after step $k (t=$tk), no flag: $r [$(st RS_R)]" >> $O
# B. closure changes
run RS_N1 "restart_file='$fx'" "initial_u_file=''" time_dim=172 $V $CT
echo "$(date +%T) B1 format-3 BBN fixture read by the variant without REPLAY: $(refused RS_N1)" >> $O
run RS_N2 "restart_file='$Q/runs/RS_C/restart_step$k.dat'" "initial_u_file=''" time_dim=200 "bendiksen_transition='STEP'" "drift_relation='SHI2005'" "outlet_backflow='LIQUID_RESERVOIR'" $CT
echo "$(date +%T) B2 format-4 file of the variant read by SHI2005 without REPLAY: $(refused RS_N2)" >> $O
run RS_N3 "restart_file='$Q/runs/RS_C/restart_step$k.dat'" "initial_u_file=''" time_dim=200 "bendiksen_transition='STEP'" "drift_relation='SHI2005'" "outlet_backflow='LIQUID_RESERVOIR'" "restart_closure_change='REPLAY'" $CT
echo "$(date +%T) B3 the same with REPLAY: $(st RS_N3) | $(grep -h 'REPLAY with constitutive' $Q/runs/RS_N3.stdout | head -1 | cut -c1-110)" >> $O
run RS_N4 "restart_file='$fx'" "initial_u_file=''" time_dim=172 "bendiksen_transition='LINEAR'" $CT
echo "$(date +%T) B4 format-3 fixture read by the legacy closure, no flag (backward compatibility): $(st RS_N4)" >> $O
# C. BDF2
run RS_BC "restart_file='$fx'" "initial_u_file=''" time_dim=234.431 "time_scheme='BDF2'" "restart_write='ALL'" checkpoint_interval_s=5.0 "restart_closure_change='REPLAY'" $V $CT
echo "$(date +%T) C1 BDF2 REPLAY from the backward-Euler fixture: $(st RS_BC) | $(grep -h -i 'backward-Euler state continued\|REPLAY with' $Q/runs/RS_BC.stdout | head -2 | cut -c1-90 | tr '\n' ' ')" >> $O
set -- $(pick RS_BC); k=$1; tk=$2
run RS_BR "restart_file='$Q/runs/RS_BC/restart_step$k.dat'" "initial_u_file=''" time_dim=234.431 "time_scheme='BDF2'" "restart_write='ALL'" checkpoint_interval_s=5.0 $V $CT
bad=$(cmpwin RS_BC RS_BR $k $tk)
if [ -z "$bad" ]; then r="PASS outputs and the final checkpoint bit for bit"; else r="FAIL differs in$bad"; fi
echo "$(date +%T) C2 BDF2 same closure, format 4, restart after step $k (t=$tk): $r [$(st RS_BR)]" >> $O
# D. combination without meaning
run RS_N5 "restart_file='$fx'" "initial_u_file=''" time_dim=172 "bendiksen_transition='LINEAR'" "outlet_backflow='GAS_RESERVOIR'" $CT
echo "$(date +%T) D GAS_RESERVOIR without a gas limit: $(refused RS_N5)" >> $O
date > $Q/logs/rst272.DONE
