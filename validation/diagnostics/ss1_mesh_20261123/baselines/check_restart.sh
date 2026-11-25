#!/bin/bash
# usage: BIN=/path/to/prims_f check_restart.sh OUT_DIR
# Regression of the native restart (round 20): the frozen baseline on N51 is run continuously for 100 s
# with restart files every 5 s, then restarted from two of them (liquid front advancing in the pipeline,
# t >= 60 s; gas head tracked in the riser, t >= 97 s). Every solver output of a restarted run, from its
# first new step on, and the final checkpoint must be identical bit for bit to the continuous run.
# Also checked: a truncated restart file and a restart file of another option set are refused.
set -u
H=$(cd "$(dirname "$0")" && pwd)
out=${1:?output directory}; mkdir -p "$out"
tag=$(date +%Y%m%dT%H%M%S)
export BIN=${BIN:?BIN (solver binary) must be set} RUNS=$out/runs DECKS=$out/decks BASE=$H/fixtures/BEN_N51_dt0.125.nml
export NOTE="regression of the native restart" WINDOW_S=${WINDOW_S:-3600} MIN_ADVANCE_S=${MIN_ADVANCE_S:-1e-5}
IC="initial_u_file='$H/fixtures/U_BEN_N51_dp250.txt'"
C=RSC_$tag
$H/run_r18_baseline.sh $C ${WALL:-7200} time_dim=100.0 "$IC" "restart_write='ALL'" checkpoint_interval_s=5.0 > "$out/$C.log" 2>&1
[ -f "$RUNS/$C/run_status.txt" ] || { echo "FAIL: continuous run missing (see $out/$C.log)"; exit 2; }
fail=0
pick() { awk -F, -v t=$1 'NR>1&&$2>=t{print $1,$2}' "$RUNS/$C/steps.csv" | while read s tm; do [ -f "$RUNS/$C/restart_step$s.dat" ] && { echo "$s $tm"; break; }; done; }
for t in 60 97; do
  set -- $(pick $t); k=$1; tk=$2
  R=RSR_${tag}_t$t
  $H/run_r18_baseline.sh $R ${WALL:-7200} time_dim=100.0 "initial_u_file=''" "restart_file='$RUNS/$C/restart_step$k.dat'" > "$out/$R.log" 2>&1
  bad=""
  for f in front.csv riser_front.csv gas_flux_limiter.csv conservation.csv boundary_conditions.csv momentum_ledger.csv; do
    a=$(awk -F, -v k=$k 'NR>1&&$1>k' "$RUNS/$C/$f" | sha256sum); b=$(awk 'NR>1' "$RUNS/$R/$f" 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
  for f in monitor.csv fields.csv junction_transmission.csv; do
    a=$(awk -F, -v t=$tk 'NR>1&&$1+0>t+1e-12' "$RUNS/$C/$f" | sha256sum); b=$(awk 'NR>1' "$RUNS/$R/$f" 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
  cmp -s "$RUNS/$C/checkpoint.dat" "$RUNS/$R/checkpoint.dat" || bad="$bad checkpoint.dat"
  if [ -z "$bad" ]; then echo "PASS restart after step $k (t = $tk s): 9 outputs and the final checkpoint identical bit for bit"
  else echo "FAIL restart after step $k (t = $tk s): differs in$bad"; fail=1; fi
done
set -- $(pick 60); k=$1
head -c 5000 "$RUNS/$C/restart_step$k.dat" > "$out/truncated_$tag.dat"
for case in "truncated:restart_file='$out/truncated_$tag.dat'" "option:restart_file='$RUNS/$C/restart_step$k.dat' front_momentum_jump='NONE'"; do
  name=${case%%:*}; ov=${case#*:}
  B=RSB_${tag}_$name
  # shellcheck disable=SC2086
  eval "$H/run_r18_baseline.sh $B 600 time_dim=62.0 \"initial_u_file=''\" $(printf '%s' "$ov" | sed "s/\([a-z_]*='[^']*'\)/\"\1\"/g")" > "$out/$B.log" 2>&1
  if grep -q "ERROR STOP restart_file" "$RUNS/$B.stdout" 2>/dev/null && [ ! -f "$RUNS/$B/run_status.txt" ]; then
    echo "PASS refusal ($name): $(grep -h 'ERROR STOP' "$RUNS/$B.stdout" | head -1)"
  else echo "FAIL refusal ($name): the incompatible restart file was not refused"; fail=1; fi
done
exit $fail
