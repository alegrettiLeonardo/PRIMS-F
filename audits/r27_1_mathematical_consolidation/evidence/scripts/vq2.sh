#!/bin/bash
# R27.1 P6 (second form of the restart check; the fixture restart files carry their own checkpoint schedule, so the
# 5-s restart files of vq.sh were never written and its RESTART lines are VOID):
#  two-stage restart WITH a variant active: C = continuous +30 s (run of vq.sh); R1 = same deck stopped exactly at an
#  accepted step time t_k of C (>= t0+12 s); R2 = restart from R1/restart.dat to the same end time.
#  Rows of C after step k and the final checkpoint must equal those of R2 bit for bit.
#  Control of the debug/release comparison with the R27 option set (default closure): T3C11.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r271; QO=$RES/r27; O=$Q/logs/vq2.log
export G27=$Q/guard OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS271=$Q/runs
while [ ! -f $Q/logs/vq.DONE ]; do sleep 30; done
V5="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V4="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='SMOOTH' bendiksen_downflow='B1984' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V1="bendiksen_transition='STEP' bendiksen_blend='SMOOTH' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
R27="bendiksen_transition='LINEAR' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
two() { cs=$1; tag=$2; opts=$3
  src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt); te=$(awk -v t=$t0 'BEGIN{print t+30}')
  C=VQ_${cs}_${tag}_C; R1=VQ_${cs}_${tag}_S1; R2=VQ_${cs}_${tag}_S2
  [ -f $Q/runs/$C/steps.csv ] || { echo "$(date +%T) $cs $tag RESTART2: NOT_RUN (continuous run missing)" >> $O; return; }
  set -- $(awk -F, -v t=$(awk -v t=$t0 'BEGIN{print t+12}') 'NR>1&&$2+0>=t{gsub(/ /,"",$2); print $1+0,$2; exit}' $Q/runs/$C/steps.csv); k=$1; tk=$2
  if [ ! -f $Q/runs/$R1/run_status.txt ]; then rm -rf $Q/runs/$R1 $Q/decks/$R1.*
    BIN271=$RES/bin/prims_f_r271b WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $R1 "restart_file='$rst'" "initial_u_file=''" time_dim=$tk "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts; fi
  s1="$(grep -E '^status=|reached_time_s|accepted_steps' $Q/runs/$R1/run_status.txt | tr '\n' ' ' | sed 's/  */ /g')"
  if [ ! -f $Q/runs/$R2/run_status.txt ]; then rm -rf $Q/runs/$R2 $Q/decks/$R2.*
    BIN271=$RES/bin/prims_f_r271b WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $R2 "restart_file='$Q/runs/$R1/restart.dat'" "initial_u_file=''" time_dim=$te "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts; fi
  s2="$(grep -E '^status=|reached_time_s|accepted_steps' $Q/runs/$R2/run_status.txt | tr '\n' ' ' | sed 's/  */ /g')"
  bad=""; n=0; rows=0
  for f in front.csv riser_front.csv gas_flux_limiter.csv conservation.csv boundary_conditions.csv momentum_ledger.csv global_balance.csv steps.csv; do
    [ -f $Q/runs/$C/$f ] || continue; n=$((n+1))
    a=$(awk -F, -v k=$k 'NR>1&&$1+0>k' $Q/runs/$C/$f | sha256sum); b=$(awk 'NR>1' $Q/runs/$R2/$f 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
  for f in monitor.csv fields.csv junction_transmission.csv; do n=$((n+1))
    a=$(awk -F, -v t=$tk 'NR>1&&$1+0>t+1e-12' $Q/runs/$C/$f | sha256sum); b=$(awk 'NR>1' $Q/runs/$R2/$f 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
  rows=$(awk -F, -v t=$tk 'NR>1&&$1+0>t+1e-12' $Q/runs/$C/monitor.csv | wc -l)
  ck=identical; cmp -s $Q/runs/$C/checkpoint.dat $Q/runs/$R2/checkpoint.dat || { ck=DIFFERS; bad="$bad checkpoint.dat"; }
  if [ -z "$bad" ]; then echo "$(date +%T) $cs $tag RESTART2: PASS split at step $k (t = $tk s): $n outputs ($rows monitor rows) and the final checkpoint identical bit for bit [stage 1: $s1; stage 2: $s2]" >> $O
  else echo "$(date +%T) $cs $tag RESTART2: FAIL split at step $k (t = $tk s): differs in$bad; final checkpoint $ck [stage 1: $s1; stage 2: $s2]" >> $O; fi
}
dbg() { cs=$1; tag=$2; opts=$3
  src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt); te=$(awk -v t=$t0 'BEGIN{print t+30}')
  C=VQ_${cs}_${tag}_C; D=VQ_${cs}_${tag}_DBG
  if [ ! -f $Q/runs/$C/run_status.txt ]; then rm -rf $Q/runs/$C $Q/decks/$C.*
    BIN271=$RES/bin/prims_f_r271b WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $C "restart_file='$rst'" "initial_u_file=''" time_dim=$te "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts; fi
  if [ ! -f $Q/runs/$D/run_status.txt ]; then rm -rf $Q/runs/$D $Q/decks/$D.*
    BIN271=$RES/bin/prims_f_r271_final_check_all WALL=5400 bash $Q/slot27b.sh LIGHT 300 bash $Q/rerun271.sh $src $D "restart_file='$rst'" "initial_u_file=''" time_dim=$te "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts; fi
  echo "$(date +%T) $cs $tag DEBUG-CONTROL: release $(grep -E '^status=|reached_time_s|accepted_steps|rejected_steps' $Q/runs/$C/run_status.txt | tr '\n' ' ' | sed 's/  */ /g'); debug $(grep -E '^status=|reached_time_s|accepted_steps|rejected_steps' $Q/runs/$D/run_status.txt | tr '\n' ' ' | sed 's/  */ /g'); errors in debug stdout: $(grep -c -i -E 'Fortran runtime error|SIGFPE|Program received signal' $Q/runs/$D.stdout); array-temporary warnings: $(grep -c 'An array temporary was created' $Q/runs/$D.stdout)" >> $O
}
two T4C05 V4 "$V4"
two T4C01 V5 "$V5"
two T3C11 V1 "$V1"
dbg T3C11 R27 "$R27"
date > $Q/logs/vq2.DONE
