#!/bin/bash
# usage: BIN=/path/prims_f [BIN_DEBUG=...] [BIN_INITA=... BIN_INITB=...] check_restart_determinism.sh OUT_DIR BE|BDF2 [extra overrides]
# Round 27 (P0.2): restart determinism contract. Frozen baseline R20_SS1_BASELINE on BEN_N51_dt0.125 + U_BEN_N51_dp250
# (as check_restart_bdf2.sh), 30 s with restart files every 2 s. Criteria fixed BEFORE running (all bit for bit):
#   D1 two independent runs with identical input: every solver output (run_status without timings) and EVERY restart
#      file, restart_step0.dat included, identical;
#   D2 restart from restart_step0.dat: every output after step 0 and the final checkpoint identical to the continuous run;
#   D3 restart from an intermediate file (t >= 10 s): idem;
#   D4 three consecutive restarts (t >= 6 s -> 14 s, -> 22 s, -> 30 s): stitched outputs and final checkpoint identical;
#   D5 (BIN_INITA/BIN_INITB given) builds whose ONLY difference is the fill pattern of uninitialised local variables
#      (-finit-real=snan -finit-integer=-999 -finit-logical=true  vs  -finit-real=zero -finit-integer=0
#      -finit-logical=false): restart_step0.dat and all outputs identical => no uninitialised local reaches a file;
#   D6 (BIN_DEBUG given, -O0 -fcheck=all -ffpe-trap=invalid,zero,overflow build of the same source): completes
#      without a runtime check or floating-point trap; outputs compared bit for bit and, if they differ, the largest
#      relative difference of every monitor column is REPORTED (no tolerance: optimisation level may reorder
#      floating-point operations; equality is not claimed then).
set -u
H=$(cd "$(dirname "$0")" && pwd)
out=${1:?output directory}; scheme=${2:?BE or BDF2}; shift 2; mkdir -p "$out"; EXTRA=("$@")
export BIN=${BIN:?BIN must be set} RUNS=$out/runs DECKS=$out/decks BASE=$H/fixtures/BEN_N51_dt0.125.nml
export NOTE="round 27 restart determinism ($scheme)" WINDOW_S=${WINDOW_S:-3600} MIN_ADVANCE_S=${MIN_ADVANCE_S:-1e-5}
IC="initial_u_file='$H/fixtures/U_BEN_N51_dp250.txt'"; NOIC="initial_u_file=''"
BD=(); [ "$scheme" = BDF2 ] && BD=("time_scheme='BDF2'" "bdf2_admissibility='HISTORY'")
TEND=${TEND:-30.0}; tag=$scheme
fail=0
STATEF="monitor.csv fields.csv conservation.csv boundary_conditions.csv momentum_ledger.csv junction_transmission.csv steps.csv"
[ "$scheme" = BDF2 ] && STATEF="$STATEF bdf2_history.csv"
run() { local id=$1; shift; $H/run_r20_baseline.sh $id ${WALL:-3600} "$@" "${BD[@]}" "${EXTRA[@]}" > "$out/$id.log" 2>&1; }
# canonical form of a CSV: the measured CPU/wall-clock columns (header contains cpu or wall) are removed; nothing else
canon() { awk -F, 'NR==1{n=0; for(i=1;i<=NF;i++) if(tolower($i)!~/cpu|wall/) keep[++n]=i}
  {s=""; for(j=1;j<=n;j++) s=s (j>1?",":"") $keep[j]; print s}' "$1" 2>/dev/null; }
same_all() { # all outputs of two complete runs (run_status without timing lines; CSV timing columns removed)
  local a=$RUNS/$1 b=$RUNS/$2 bad=""
  for f in $(cd $a && ls *.csv *.dat 2>/dev/null); do
    case $f in results_*) continue;; esac
    case $f in *.csv) [ "$(canon $a/$f | sha256sum)" = "$(canon $b/$f | sha256sum)" ] || bad="$bad $f";;
                *) cmp -s $a/$f $b/$f || bad="$bad $f";; esac; done
  diff -q <(grep -v -E 'seconds|cpu|wall|run_id|out_dir|started|finished|hostname|date' $a/run_status.txt) \
          <(grep -v -E 'seconds|cpu|wall|run_id|out_dir|started|finished|hostname|date' $b/run_status.txt) > /dev/null || bad="$bad run_status.txt"
  echo "$bad"; }
after() { # rows of $1 (continuous) after step k / time t vs all rows of restarted $2, for one file; empty = identical
  local f=$3 k=$4 t=$5 key; key=$(head -1 $RUNS/$1/$f | tr -d '\r' | cut -d, -f1)
  if [ "$key" = step ]; then a=$(canon $RUNS/$1/$f | awk -F, -v k="$k" 'NR>1&&$1+0>k+0' | sha256sum); else a=$(canon $RUNS/$1/$f | awk -F, -v t="$t" 'NR>1&&$1+0>t+1e-12' | sha256sum); fi
  b=$(canon $RUNS/$2/$f | awk 'NR>1' | sha256sum); [ "$a" = "$b" ] || echo -n " $f"; }
pick() { awk -F, -v t=$2 'NR>1&&$2+0>=t{print $1,$2}' "$RUNS/$1/steps.csv" | while read s tm; do [ -f "$RUNS/$1/restart_step$s.dat" ] && { echo "$s $tm"; break; }; done; }
# last restart file of a segment that is NOT the termination file: the last step of a run is shortened to land on
# time_dim, so continuing from the termination state cannot reproduce a continuous run step for step
lastck() { local r=$1 tend=$2; awk -F, -v t=$tend 'NR>1&&$2+0<t-1e-9{print $1}' "$RUNS/$r/steps.csv" | while read s; do [ -f "$RUNS/$r/restart_step$s.dat" ] && echo $s; done | tail -1; }
cols() { head -1 $RUNS/$1/steps.csv; }

C=C_$tag; C2=C2_$tag
run $C time_dim=$TEND "$IC" "restart_write='ALL'" checkpoint_interval_s=2.0
run $C2 time_dim=$TEND "$IC" "restart_write='ALL'" checkpoint_interval_s=2.0
[ -f $RUNS/$C/run_status.txt ] || { echo "FAIL: continuous run missing ($out/$C.log)"; exit 2; }
nrst=$(ls $RUNS/$C/restart_step*.dat | wc -l)
bad=$(same_all $C $C2); [ -z "$bad" ] && echo "PASS D1 $tag independent runs: all outputs and $nrst restart files (incl. restart_step0.dat) identical" || { echo "FAIL D1 $tag differs:$bad"; fail=1; }

R=R0_$tag; run $R time_dim=$TEND "$NOIC" "restart_file='$RUNS/$C/restart_step0.dat'"
bad=""; for f in $STATEF; do bad="$bad$(after $C $R $f 0 0)"; done; cmp -s $RUNS/$C/checkpoint.dat $RUNS/$R/checkpoint.dat || bad="$bad checkpoint.dat"
[ -z "$bad" ] && echo "PASS D2 $tag restart from restart_step0.dat: outputs after step 0 and final checkpoint identical" || { echo "FAIL D2 $tag restart from step 0 differs:$bad"; fail=1; }

set -- $(pick $C 10); k=$1; tk=$2; R=RM_$tag
run $R time_dim=$TEND "$NOIC" "restart_file='$RUNS/$C/restart_step$k.dat'"
bad=""; for f in $STATEF; do bad="$bad$(after $C $R $f $k $tk)"; done; cmp -s $RUNS/$C/checkpoint.dat $RUNS/$R/checkpoint.dat || bad="$bad checkpoint.dat"
[ -z "$bad" ] && echo "PASS D3 $tag restart after step $k (t = $tk s): outputs and final checkpoint identical" || { echo "FAIL D3 $tag restart after step $k differs:$bad"; fail=1; }

# D4: chain of three restarts
set -- $(pick $C 6); k1=$1; t1=$2
run CH1_$tag time_dim=14.0 "$NOIC" "restart_file='$RUNS/$C/restart_step$k1.dat'" "restart_write='ALL'" checkpoint_interval_s=2.0
k2=$(lastck CH1_$tag 14.0); f2=$RUNS/CH1_$tag/restart_step$k2.dat
run CH2_$tag time_dim=22.0 "$NOIC" "restart_file='$f2'" "restart_write='ALL'" checkpoint_interval_s=2.0
k3=$(lastck CH2_$tag 22.0); f3=$RUNS/CH2_$tag/restart_step$k3.dat
run CH3_$tag time_dim=$TEND "$NOIC" "restart_file='$f3'"
bad=""
for f in $STATEF; do
  key=$(head -1 $RUNS/$C/$f | tr -d '\r' | cut -d, -f1)
  if [ "$key" = step ]; then a=$(canon $RUNS/$C/$f | awk -F, -v k="$k1" 'NR>1&&$1+0>k+0' | sha256sum)
    b=$( { canon $RUNS/CH1_$tag/$f | awk -F, -v k="$k2" 'NR>1&&$1+0<=k+0'; canon $RUNS/CH2_$tag/$f | awk -F, -v k="$k3" 'NR>1&&$1+0<=k+0'; canon $RUNS/CH3_$tag/$f | awk 'NR>1'; } | sha256sum)
  else a=$(canon $RUNS/$C/$f | awk -F, -v t="$t1" 'NR>1&&$1+0>t+1e-12' | sha256sum)
    t2=$(awk -F, -v k="$k2" '$1+0==k+0{print $2+0}' $RUNS/CH1_$tag/steps.csv); t3=$(awk -F, -v k="$k3" '$1+0==k+0{print $2+0}' $RUNS/CH2_$tag/steps.csv)
    b=$( { canon $RUNS/CH1_$tag/$f | awk -F, -v t="$t2" 'NR>1&&$1+0<=t+1e-12'; canon $RUNS/CH2_$tag/$f | awk -F, -v t="$t3" 'NR>1&&$1+0<=t+1e-12'; canon $RUNS/CH3_$tag/$f | awk 'NR>1'; } | sha256sum); fi
  [ "$a" = "$b" ] || bad="$bad $f"; done
cmp -s $RUNS/$C/checkpoint.dat $RUNS/CH3_$tag/checkpoint.dat || bad="$bad checkpoint.dat"
[ -z "$bad" ] && echo "PASS D4 $tag three consecutive restarts (steps $k1 -> $k2 -> $k3): stitched outputs and final checkpoint identical" || { echo "FAIL D4 $tag chain differs:$bad"; fail=1; }

if [ -n "${BIN_INITA:-}" ] && [ -n "${BIN_INITB:-}" ]; then
  BIN=$BIN_INITA run IA_$tag time_dim=$TEND "$IC" "restart_write='ALL'" checkpoint_interval_s=2.0
  BIN=$BIN_INITB run IB_$tag time_dim=$TEND "$IC" "restart_write='ALL'" checkpoint_interval_s=2.0
  n0=$(cmp -l $RUNS/IA_$tag/restart_step0.dat $RUNS/IB_$tag/restart_step0.dat 2>/dev/null | wc -l)
  bad=$(same_all IA_$tag IB_$tag)
  [ -z "$bad" ] && echo "PASS D5 $tag fill patterns snan/-999/true vs zero/0/false: restart_step0.dat and all outputs identical" || { echo "FAIL D5 $tag fill-pattern builds differ:$bad (restart_step0.dat: $n0 bytes)"; fail=1; }
fi
if [ -n "${BIN_DEBUG:-}" ]; then
  BIN=$BIN_DEBUG WALL=${WALL_DEBUG:-14400} run DBG_$tag time_dim=$TEND "$IC" "restart_write='ALL'" checkpoint_interval_s=2.0
  if grep -q 'termination_reason=COMPLETED' $RUNS/DBG_$tag/run_status.txt 2>/dev/null; then
    bad=$(same_all $C DBG_$tag)
    if [ -z "$bad" ]; then echo "PASS D6 $tag debug -O0 -fcheck=all build: completed, all outputs identical to the release build"
    else echo "INFO D6 $tag debug build completed without runtime-check/FPE trap; differs from release in:$bad"
      python3 - $RUNS/$C/monitor.csv $RUNS/DBG_$tag/monitor.csv <<'EOF'
import sys,csv
a=list(csv.reader(open(sys.argv[1]))); b=list(csv.reader(open(sys.argv[2])))
h=a[0]; n=min(len(a),len(b)); worst=[]
for j,c in enumerate(h):
    m=0.0
    for i in range(1,n):
        try: x=float(a[i][j]); y=float(b[i][j])
        except: continue
        d=abs(x-y)/max(abs(x),abs(y),1e-300); m=max(m,d)
    worst.append((m,c))
worst.sort(reverse=True); print('  rows',len(a)-1,len(b)-1,'largest relative differences:',', '.join(f'{c} {m:.2e}' for m,c in worst[:5]))
EOF
    fi
  else echo "FAIL D6 $tag debug build did not complete: $(grep -h -E 'Fortran runtime|Floating|ERROR' $RUNS/DBG_$tag*.stdout $out/DBG_$tag.log 2>/dev/null | head -2)"; fail=1; fi
fi
exit $fail
