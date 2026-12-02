#!/bin/bash
# R27.1 P6: restart (bitwise) and debug-build checks WITH the experimental closure variants active.
#  (1) continuous run with restart files every 5 s, restart from the first file at t >= t0+12 s, every output row after
#      the restart step and the final checkpoint compared bit for bit (method of baselines/check_restart.sh);
#  (2) the same continuous run with the -fcheck=all debug binary: must end without a runtime check, and is compared
#      with the release run (final time, status, max relative difference of the final checkpoint).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r271; QO=$RES/r27; O=$Q/logs/vq.log
export G27=$Q/guard OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 RUNS271=$Q/runs
V5="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V4="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='SMOOTH' bendiksen_downflow='B1984' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V1="bendiksen_transition='STEP' bendiksen_blend='SMOOTH' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
one() { cs=$1; tag=$2; opts=$3
  src=$RES/r26/runs/M26L_$cs; rst=$QO/decks/FA_$cs.restart_source.dat
  t0=$(awk -F= '/reached_time_s/{print $2+0}' $src/run_status.txt); te=$(awk -v t=$t0 'BEGIN{print t+30}')
  C=VQ_${cs}_${tag}_C; R=VQ_${cs}_${tag}_R; D=VQ_${cs}_${tag}_DBG
  if [ ! -f $Q/runs/$C/run_status.txt ]; then rm -rf $Q/runs/$C $Q/decks/$C.*
    BIN271=$RES/bin/prims_f_r271b WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $C "restart_file='$rst'" "initial_u_file=''" time_dim=$te "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts; fi
  k=""; tk=""
  while read s tm; do [ -f $Q/runs/$C/restart_step$s.dat ] && { k=$s; tk=$tm; break; }; done < <(awk -F, -v t=$(awk -v t=$t0 'BEGIN{print t+12}') 'NR>1&&$2>=t{print $1,$2}' $Q/runs/$C/steps.csv)
  cst="$(grep -E '^status=|reached_time_s' $Q/runs/$C/run_status.txt | tr '\n' ' ' | sed 's/  */ /g')"
  if [ -z "$k" ]; then echo "$(date +%T) $cs $tag RESTART: NOT_RUN (no restart file at t >= t0+12; continuous: $cst)" >> $O
  else
    if [ ! -f $Q/runs/$R/run_status.txt ]; then rm -rf $Q/runs/$R $Q/decks/$R.*
      BIN271=$RES/bin/prims_f_r271b WALL=2400 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun271.sh $src $R "restart_file='$Q/runs/$C/restart_step$k.dat'" "initial_u_file=''" time_dim=$te "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts; fi
    bad=""; n=0
    for f in front.csv riser_front.csv gas_flux_limiter.csv conservation.csv boundary_conditions.csv momentum_ledger.csv global_balance.csv; do
      [ -f $Q/runs/$C/$f ] || continue; n=$((n+1))
      a=$(awk -F, -v k=$k 'NR>1&&$1>k' $Q/runs/$C/$f | sha256sum); b=$(awk 'NR>1' $Q/runs/$R/$f 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
    for f in monitor.csv fields.csv junction_transmission.csv; do n=$((n+1))
      a=$(awk -F, -v t=$tk 'NR>1&&$1+0>t+1e-12' $Q/runs/$C/$f | sha256sum); b=$(awk 'NR>1' $Q/runs/$R/$f 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
    cmp -s $Q/runs/$C/checkpoint.dat $Q/runs/$R/checkpoint.dat || bad="$bad checkpoint.dat"
    rst2="$(grep -E '^status=|reached_time_s' $Q/runs/$R/run_status.txt | tr '\n' ' ' | sed 's/  */ /g')"
    if [ -z "$bad" ]; then echo "$(date +%T) $cs $tag RESTART: PASS after step $k (t = $tk s): $n outputs and the final checkpoint identical bit for bit (continuous: $cst; restarted: $rst2)" >> $O
    else echo "$(date +%T) $cs $tag RESTART: FAIL after step $k (t = $tk s): differs in$bad (continuous: $cst; restarted: $rst2)" >> $O; fi
  fi
  if [ ! -f $Q/runs/$D/run_status.txt ]; then rm -rf $Q/runs/$D $Q/decks/$D.*
    BIN271=$RES/bin/prims_f_r271_final_check_all WALL=5400 bash $Q/slot27b.sh LIGHT 300 bash $Q/rerun271.sh $src $D "restart_file='$rst'" "initial_u_file=''" time_dim=$te "domain_monitor='WARN'" "restart_write='ALL'" checkpoint_interval_s=5.0 $opts; fi
  dst="$(grep -E '^status=|reached_time_s|termination_reason' $Q/runs/$D/run_status.txt 2>/dev/null | tr '\n' ' ' | sed 's/  */ /g')"
  rt=$(grep -c -i -E "Fortran runtime error|At line .* of file|SIGFPE|Floating-point exception|Backtrace" $Q/runs/$D.stdout 2>/dev/null)
  md=$(python3 - $Q/runs/$C/checkpoint.dat $Q/runs/$D/checkpoint.dat <<'PY'
import sys
def rd(p):
    out=[]
    try:
        for ln in open(p).read().split('\n')[2:]:
            for x in ln.split():
                try: out.append(float(x))
                except ValueError: pass
    except OSError: pass
    return out
a,b=rd(sys.argv[1]),rd(sys.argv[2])
if not a or len(a)!=len(b): print('not comparable (%d vs %d values)'%(len(a),len(b)))
else: print('%.3e'%max(abs(x-y)/max(abs(x),abs(y),1e-300) for x,y in zip(a,b) if max(abs(x),abs(y))>1e-12))
PY
)
  same=differs; cmp -s $Q/runs/$C/checkpoint.dat $Q/runs/$D/checkpoint.dat && same=identical
  echo "$(date +%T) $cs $tag DEBUG(-fcheck=all): $dst; runtime-check/FPE lines in stdout: $rt; final checkpoint vs release: $same, max relative difference $md" >> $O
}
one T4C05 V4 "$V4"
one T4C01 V5 "$V5"
one T3C11 V1 "$V1"
date > $Q/logs/vq.DONE
