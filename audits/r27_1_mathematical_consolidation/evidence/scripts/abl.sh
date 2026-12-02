#!/bin/bash
# R27.1 closure/option ablation on the deterministic fixtures (restart at the last accepted state of the R26 runs).
# usage: abl.sh STREAM NSTREAMS   (jobs are split round-robin between streams; each run goes through the semaphore)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r271; QO=$RES/r27
export BIN271=$RES/bin/prims_f_r271b G27=$Q/guard OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS271=$Q/runs
S=$1; N=$2; k=0
CFG=(
"R27|bendiksen_transition='LINEAR' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
"A00|bendiksen_transition='LINEAR' recovery_root_test='RESIDUAL' junction_seal_flux_scale='FLUX'"
"A10|bendiksen_transition='LINEAR' recovery_root_test='RESIDUAL' junction_seal_flux_scale='ACOUSTIC'"
"A01|bendiksen_transition='LINEAR' recovery_root_test='BRACKET' junction_seal_flux_scale='FLUX'"
"V1|bendiksen_transition='STEP' bendiksen_blend='SMOOTH' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
"V1R|bendiksen_transition='STEP' bendiksen_blend='SMOOTH' recovery_root_test='RESIDUAL' junction_seal_flux_scale='ACOUSTIC'"
"V2|bendiksen_transition='STEP' bendiksen_form='BBN_SIN2' bendiksen_blend='SMOOTH' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
"V3|bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='SMOOTH' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
"V4|bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='SMOOTH' bendiksen_downflow='B1984' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
"V5|bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
)
for c in A:T4C01 A:T4C05 A:T3C11 A:T3C05 B:T3C04 B:T4C09 B:T4C06 B:T3C03 A:T3C12 A:T3C06 A:T3C08; do
  fam=${c%%:*}; cs=${c#*:}
  if [ $fam = A ]; then src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat; add=30; else src=$RES/r26/runs/M26_$cs; rst=$QO/decks/FB_$cs.restart_source.dat; add=20; fi
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt)
  for e in "${CFG[@]}"; do
    tag=${e%%|*}; opts=${e#*|}; k=$((k+1))
    [ $((k % N)) = $((S % N)) ] || continue
    id=AB_${cs}_$tag
    [ -f $Q/runs/$id/run_status.txt ] && continue
    rm -rf $Q/runs/$id $Q/decks/$id.*
    WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $id "restart_file='$rst'" "initial_u_file=''" \
      "time_dim=$(awk -v t=$t0 -v a=$add 'BEGIN{print t+a}')" "domain_monitor='WARN'" $opts
    echo "$(date +%H:%M:%S) $id t0=$t0: $(grep -E '^status=|reached_time_s|termination_reason|last_rejection_status' $Q/runs/$id/run_status.txt 2>/dev/null | tr '\n' ' ' | sed 's/  */ /g')" >> $Q/logs/abl.log
  done
done
date > $Q/logs/abl_$S.DONE
