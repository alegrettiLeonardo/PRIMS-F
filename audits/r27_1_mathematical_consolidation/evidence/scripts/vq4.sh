#!/bin/bash
# R27.1 P6: is the debug/release divergence seen WITH the variants round-off amplification or uninitialised memory?
# Two -O2 builds of HEAD that differ only in the initial value of every uninitialised variable (method of the R27 P0.2
# determinism contract): A = snan/-999/true, B = zero/0/false. The same variant run with A and with B must be identical
# bit for bit; a signalling NaN reaching the arithmetic of build A would also change its results.
exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r271; QO=$RES/r27; O=$Q/logs/vq4.log
export G27=$Q/guard OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS271=$Q/runs
T=$Q/build_init; rm -rf $T; mkdir -p $T; (cd $W && git archive HEAD scr Makefile | tar -x -C $T)
BF='-std=f2018 -Wall -Wextra -Wno-unused-parameter -Wno-unused-dummy-argument -fimplicit-none -ffree-line-length-none -fopenmp -Wa,--noexecstack'
for v in A B; do
  if [ $v = A ]; then fl="-finit-real=snan -finit-integer=-999 -finit-logical=true -finit-character=88"; else fl="-finit-real=zero -finit-integer=0 -finit-logical=false -finit-character=32"; fi
  (cd $T && nice -n 10 make -s all DIR_OBJ=tmp/i$v EXE=bin/i$v FFLAGS="$BF -Jtmp/i$v -Itmp/i$v -Iscr -O2 $fl" > build_$v.log 2>&1) && cp $T/bin/i$v $RES/bin/prims_f_r271_init$v && echo "$(date +%T) built prims_f_r271_init$v $(sha256sum $RES/bin/prims_f_r271_init$v | cut -c1-16) (HEAD $(git -C $W rev-parse --short HEAD))" >> $O || echo "$(date +%T) BUILD FAILED init$v" >> $O
done
V5="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V4="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='SMOOTH' bendiksen_downflow='B1984' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V1="bendiksen_transition='STEP' bendiksen_blend='SMOOTH' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
ini() { cs=$1; tag=$2; opts=$3
  src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt); te=$(awk -v t=$t0 'BEGIN{print t+30}')
  for v in A B; do id=VQ_${cs}_${tag}_I$v
    [ -f $Q/runs/$id/run_status.txt ] && continue; rm -rf $Q/runs/$id $Q/decks/$id.*
    BIN271=$RES/bin/prims_f_r271_init$v WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $id "restart_file='$rst'" "initial_u_file=''" time_dim=$te "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts
  done
  A=$Q/runs/VQ_${cs}_${tag}_IA; B=$Q/runs/VQ_${cs}_${tag}_IB; C=$Q/runs/VQ_${cs}_${tag}_C; bad=""
  for f in monitor.csv fields.csv conservation.csv junction_transmission.csv boundary_conditions.csv momentum_ledger.csv checkpoint.dat; do cmp -s $A/$f $B/$f || bad="$bad $f"; done
  rel=identical; cmp -s $A/checkpoint.dat $C/checkpoint.dat || rel=differs
  sa="$(grep -E '^status=|accepted_steps|rejected_steps' $A/run_status.txt | tr '\n' ' ')"; sb="$(grep -E '^status=|accepted_steps|rejected_steps' $B/run_status.txt | tr '\n' ' ')"; sc="$(grep -E '^status=|accepted_steps|rejected_steps' $C/run_status.txt | tr '\n' ' ')"
  if [ -z "$bad" ]; then echo "$(date +%T) $cs $tag INIT A/B: PASS - 6 outputs and the final checkpoint identical bit for bit [A: $sa| B: $sb]; -O2 init build vs release build checkpoint: $rel [release: $sc]" >> $O
  else echo "$(date +%T) $cs $tag INIT A/B: FAIL - differs in$bad [A: $sa| B: $sb| release: $sc]" >> $O; fi
}
ini T3C11 V1 "$V1"
ini T4C05 V4 "$V4"
ini T4C01 V5 "$V5"
date > $Q/logs/vq4.DONE
