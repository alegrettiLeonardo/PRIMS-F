#!/bin/bash
# R27.1 P6 (third and valid form of the restart check with variants): MID-RUN restart files.
# The fixture restart files carry the checkpoint schedule of the R26 run (interval 60 s), so a window of +65 s is used
# to obtain restart_step files; the run is restarted from the first one at t >= t0+5 s that is not the final step.
# Compared bit for bit (rows after the restart step): the 9 outputs of baselines/check_restart.sh + steps-indexed
# global_balance.csv EXCLUDING its three cumulative-residual columns (they restart from zero; reported separately)
# + the final checkpoint. If the continuous run stops before the end, the restarted run must stop identically.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r271; QO=$RES/r27; O=$Q/logs/vq3.log
S=$Q/gbdiff.py
export G27=$Q/guard OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS271=$Q/runs BIN271=$RES/bin/prims_f_r271b
while [ ! -f $Q/logs/vq2.DONE ]; do sleep 30; done
V5="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V4="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='SMOOTH' bendiksen_downflow='B1984' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
R27="bendiksen_transition='LINEAR' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
mid() { cs=$1; tag=$2; opts=$3; win=$4; C=$5; R=VQ_${cs}_${tag}_M
  src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt); te=$(awk -v t=$t0 -v w=$win 'BEGIN{print t+w}')
  if [ ! -f $Q/runs/$C/run_status.txt ]; then rm -rf $Q/runs/$C $Q/decks/$C.*
    WALL=3000 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $C "restart_file='$rst'" "initial_u_file=''" time_dim=$te "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts; fi
  cst="$(grep -E '^status=|reached_time_s|accepted_steps' $Q/runs/$C/run_status.txt | tr '\n' ' ' | sed 's/  */ /g')"
  last=$(tail -1 $Q/runs/$C/steps.csv | cut -d, -f1); k=""; tk=""
  while read s tm; do [ -f $Q/runs/$C/restart_step$s.dat ] && [ "$s" -lt "$last" ] && { k=$s; tk=$tm; break; }; done < <(awk -F, -v t=$(awk -v t=$t0 'BEGIN{print t+5}') 'NR>1&&$2+0>=t{print $1+0,$2}' $Q/runs/$C/steps.csv)
  [ -z "$k" ] && { echo "$(date +%T) $cs $tag RESTART(mid-run): NOT_RUN - no mid-run restart file (continuous: $cst)" >> $O; return; }
  te2=$(grep -o "time_dim=[0-9.eE+-]*" $Q/decks/$C.nml | tail -1 | cut -d= -f2)
  if [ ! -f $Q/runs/$R/run_status.txt ]; then rm -rf $Q/runs/$R $Q/decks/$R.*
    WALL=3000 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $R "restart_file='$Q/runs/$C/restart_step$k.dat'" "initial_u_file=''" time_dim=${te2:-$te} "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts; fi
  rs="$(grep -E '^status=|reached_time_s|accepted_steps' $Q/runs/$R/run_status.txt | tr '\n' ' ' | sed 's/  */ /g')"
  bad=""; n=0
  for f in front.csv riser_front.csv gas_flux_limiter.csv conservation.csv boundary_conditions.csv momentum_ledger.csv; do
    [ -f $Q/runs/$C/$f ] || continue; n=$((n+1))
    a=$(awk -F, -v k=$k 'NR>1&&$1+0>k' $Q/runs/$C/$f | sha256sum); b=$(awk 'NR>1' $Q/runs/$R/$f 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
  for f in monitor.csv fields.csv junction_transmission.csv; do n=$((n+1))
    a=$(awk -F, -v t=$tk 'NR>1&&$1+0>t+1e-12' $Q/runs/$C/$f | sha256sum); b=$(awk 'NR>1' $Q/runs/$R/$f 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
  cmp -s $Q/runs/$C/checkpoint.dat $Q/runs/$R/checkpoint.dat || bad="$bad checkpoint.dat"
  gb="$(python3 $S $Q/runs/$C/global_balance.csv $Q/runs/$R/global_balance.csv $k 2>&1 | tail -1)"
  rows=$(awk -F, -v k=$k 'NR>1&&$1+0>k' $Q/runs/$C/steps.csv | wc -l)
  if [ -z "$bad" ]; then echo "$(date +%T) $cs $tag RESTART(mid-run): PASS after step $k (t = $tk s), $rows steps after the restart: $n outputs and the final checkpoint identical bit for bit [continuous: $cst | restarted: $rs] global_balance.csv: $gb" >> $O
  else echo "$(date +%T) $cs $tag RESTART(mid-run): FAIL after step $k (t = $tk s): differs in$bad [continuous: $cst | restarted: $rs] global_balance.csv: $gb" >> $O; fi
}
mid T3C11 R27 "$R27" 30 VQ_T3C11_R27_C
mid T4C05 V4 "$V4" 65 VQ_T4C05_V4_C65
mid T4C01 V5 "$V5" 65 VQ_T4C01_V5_C65
date > $Q/logs/vq3.DONE
