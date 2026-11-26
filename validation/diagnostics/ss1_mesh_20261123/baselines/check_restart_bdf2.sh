#!/bin/bash
# usage: BIN=/path/to/prims_f [IC_FILE=initial state] check_restart_bdf2.sh OUT_DIR [extra overrides ...]
# Regression of the native restart with the BDF2 history (round 21, restart format 3). The frozen baseline
# R20_SS1_BASELINE with time_scheme='BDF2', bdf2_admissibility='HISTORY' (plus the extra overrides, e.g. the MUSCL
# reconstruction) is run continuously for 110 s with restart files every 5 s, then restarted from two of them
# (liquid front advancing in the pipeline, t >= 60 s; gas head tracked in the riser, t >= 97 s). Every solver
# output of a restarted run, from its first new step on (including bdf2_steps.csv and bdf2_history.csv), and the
# final checkpoint must be identical bit for bit to the continuous run.
# Refusals: a truncated BDF2 restart file; a BDF2 restart file read by a backward-Euler run ("berd": the history would be
# dropped silently). Accepted with a message: a backward-Euler restart file read by a BDF2 run (first step backward Euler).
set -u
H=$(cd "$(dirname "$0")" && pwd)
out=${1:?output directory}; shift; mkdir -p "$out"
EXTRA=("$@")
tag=$(date +%Y%m%dT%H%M%S)
export BIN=${BIN:?BIN (solver binary) must be set} RUNS=$out/runs DECKS=$out/decks BASE=$H/fixtures/BEN_N51_dt0.125.nml
export NOTE="regression of the native restart with the BDF2 history" WINDOW_S=${WINDOW_S:-3600} MIN_ADVANCE_S=${MIN_ADVANCE_S:-1e-5}
IC="initial_u_file='${IC_FILE:-$H/fixtures/U_BEN_N51_dp250.txt}'"
BD=("time_scheme='BDF2'" "bdf2_admissibility='HISTORY'")
C=RBC_$tag
$H/run_r20_baseline.sh $C ${WALL:-7200} time_dim=110.0 "$IC" "restart_write='ALL'" checkpoint_interval_s=5.0 "${BD[@]}" "${EXTRA[@]}" > "$out/$C.log" 2>&1
[ -f "$RUNS/$C/run_status.txt" ] || { echo "FAIL: continuous run missing (see $out/$C.log)"; exit 2; }
fail=0
pick() { awk -F, -v t=$1 'NR>1&&$2>=t{print $1,$2}' "$RUNS/$C/steps.csv" | while read s tm; do [ -f "$RUNS/$C/restart_step$s.dat" ] && { echo "$s $tm"; break; }; done; }
for t in 60 97; do
  set -- $(pick $t); k=$1; tk=$2
  R=RBR_${tag}_t$t
  $H/run_r20_baseline.sh $R ${WALL:-7200} time_dim=110.0 "initial_u_file=''" "restart_file='$RUNS/$C/restart_step$k.dat'" "${BD[@]}" "${EXTRA[@]}" > "$out/$R.log" 2>&1
  bad=""
  for f in front.csv riser_front.csv gas_flux_limiter.csv conservation.csv boundary_conditions.csv momentum_ledger.csv bdf2_steps.csv bdf2_history.csv; do
    a=$(awk -F, -v k=$k 'NR>1&&$1>k' "$RUNS/$C/$f" | sha256sum); b=$(awk 'NR>1' "$RUNS/$R/$f" 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
  for f in monitor.csv fields.csv junction_transmission.csv; do
    a=$(awk -F, -v t=$tk 'NR>1&&$1+0>t+1e-12' "$RUNS/$C/$f" | sha256sum); b=$(awk 'NR>1' "$RUNS/$R/$f" 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
  cmp -s "$RUNS/$C/checkpoint.dat" "$RUNS/$R/checkpoint.dat" || bad="$bad checkpoint.dat"
  nb=$(awk -F, -v k=$k 'NR>1&&$1>k&&$4=="BDF2"' "$RUNS/$C/bdf2_steps.csv" | wc -l)
  if [ -z "$bad" ]; then echo "PASS restart after step $k (t = $tk s): 11 outputs and the final checkpoint identical bit for bit ($nb BDF2 steps after the restart)"
  else echo "FAIL restart after step $k (t = $tk s): differs in$bad"; fail=1; fi
done
set -- $(pick 60); k=$1
head -c 5000 "$RUNS/$C/restart_step$k.dat" > "$out/truncated_$tag.dat"
refusal() { name=$1; B=RBB_${tag}_$name
  if grep -q "ERROR STOP restart_file" "$RUNS/$B.stdout" 2>/dev/null && [ ! -f "$RUNS/$B/run_status.txt" ]; then
    echo "PASS refusal ($name): $(grep -h 'ERROR STOP' "$RUNS/$B.stdout" | head -1)"
  else echo "FAIL refusal ($name): the incompatible restart file was not refused"; fail=1; fi; }
$H/run_r20_baseline.sh RBB_${tag}_truncated 600 time_dim=62.0 "initial_u_file=''" "restart_file='$out/truncated_$tag.dat'" "${BD[@]}" "${EXTRA[@]}" > "$out/RBB_${tag}_truncated.log" 2>&1
refusal truncated
# a backward-Euler run must not read (and drop) the BDF2 history
$H/run_r20_baseline.sh RBB_${tag}_berd 600 time_dim=62.0 "initial_u_file=''" "restart_file='$RUNS/$C/restart_step$k.dat'" "${EXTRA[@]}" > "$out/RBB_${tag}_berd.log" 2>&1
refusal berd
# a BDF2 run may start from a backward-Euler file: the first step is backward Euler (logged reason EVENT, since
# the step counter of a restarted run is not zero; START is only the first step of a run from an initial state)
E=RBE_$tag
$H/run_r20_baseline.sh $E ${WALL:-7200} time_dim=62.0 "$IC" "restart_write='ALL'" checkpoint_interval_s=5.0 "${EXTRA[@]}" > "$out/$E.log" 2>&1
set -- $(awk -F, 'NR>1&&$2>=55{print $1,$2}' "$RUNS/$E/steps.csv" | while read s tm; do [ -f "$RUNS/$E/restart_step$s.dat" ] && { echo "$s $tm"; break; }; done); ke=$1
X=RBX_$tag
$H/run_r20_baseline.sh $X 600 time_dim=62.0 "initial_u_file=''" "restart_file='$RUNS/$E/restart_step$ke.dat'" "${BD[@]}" "${EXTRA[@]}" > "$out/$X.log" 2>&1
first=$(awk -F, 'NR==2{print $4","$5}' "$RUNS/$X/bdf2_steps.csv" 2>/dev/null)
if [ -f "$RUNS/$X/run_status.txt" ] && [ "${first%%,*}" = "BE" ] && grep -q 'termination_reason=COMPLETED' "$RUNS/$X/run_status.txt"; then echo "PASS backward-Euler file read by a BDF2 run: first step $first, then $(awk -F, 'NR>2&&$4=="BDF2"' "$RUNS/$X/bdf2_steps.csv" | wc -l) BDF2 steps"
else echo "FAIL backward-Euler file read by a BDF2 run (first step '$first')"; fail=1; fi
exit $fail
