#!/bin/bash
# usage: BIN=/path/to/prims_f check_remap_ledger_bdf2.sh OUT_DIR [--no-restart]
# Round 23 (P0.3): regression of the defect fixed by 6bc0cc8 (outlet remap of the riser head with BDF2).
# BURR_ISOTHERMAL_SS1_ROBUST (riser_head_exit='REMAP'), N51, BDF2 + HISTORY, dt_max 0.0625 s, 130 s from the
# isothermal fixture U_ISO_N51_dp250: the gas head leaves the riser twice (t ~ 44.6 s and ~ 122.9 s).
#  1. ledger: at least one exit remap, bdf2_event_restarts >= exits, and the monitor mass balance closes
#     (max |balance| <= 1e-9 kg for liquid and gas; the defect gives 1e-2 ... 1.5e-1 kg);
#  2. restart across the exit: a run restarted from the last restart file before the first exit reproduces the
#     continuous run bit for bit (monitor rows after the restart time, riser_head_exit.csv, bdf2_steps.csv,
#     final checkpoint).
# Expected: binary of a2a3150 (prims_f_r22e) FAIL in 1; 6bc0cc8 (prims_f_r22f) and later PASS in 1 and 2.
set -u
H=$(cd "$(dirname "$0")" && pwd)
out=${1:?output directory}; shift; mkdir -p "$out"
dorst=1; [ "${1:-}" = "--no-restart" ] && dorst=0
tag=$(date +%Y%m%dT%H%M%S)
export BIN=${BIN:?BIN must be set} RUNS=$out/runs DECKS=$out/decks BASE=$H/fixtures/BEN_N51_dt0.125.nml
export NOTE="round 23 P0.3: remap/BDF2 ledger regression" WINDOW_S=${WINDOW_S:-3600} MIN_ADVANCE_S=${MIN_ADVANCE_S:-1e-5}
O=(time_dim=130.0 dt_max_s=0.0625 global_balance=.true. "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'")
# REUSE_CONT=<id of a continuous run already in OUT_DIR/runs>: checks only, no new continuous run
C=${REUSE_CONT:-RLX_$tag}
[ -n "${REUSE_CONT:-}" ] || $H/run_baseline.sh BURR_ISOTHERMAL_SS1_ROBUST $C ${WALL:-7200} "${O[@]}" \
  "initial_u_file='$H/fixtures/U_ISO_N51_dp250.txt'" "restart_write='ALL'" checkpoint_interval_s=5.0 > "$out/$C.log" 2>&1
S=$RUNS/$C/run_status.txt
[ -f "$S" ] || { echo "FAIL: continuous run missing (see $out/$C.log)"; exit 2; }
g(){ awk -F= -v k=$1 '$1==k{print $2}' "$S" | awk '{print $1}'; }
nx=$(g riser_head_exit_remaps); ne=$(g bdf2_event_restarts); bl=$(g mass_balance_max_abs_liquid_kg); bg=$(g mass_balance_max_abs_gas_kg); tr=$(g termination_reason)
fail=0
if python3 -c "import sys; nx,ne,bl,bg=int('${nx:-0}'),int('${ne:-0}'),float('${bl:-1}'),float('${bg:-1}'); sys.exit(0 if nx>=1 and ne>=nx and bl<=1e-9 and bg<=1e-9 else 1)"; then
  echo "PASS ledger: $nx exit remaps, $ne BDF2 event restarts, max |balance| liquid $bl kg, gas $bg kg ($tr)"
else echo "FAIL ledger: exits ${nx:-?}, event restarts ${ne:-?}, max |balance| liquid ${bl:-?} kg, gas ${bg:-?} kg ($tr)"; fail=1; fi
[ $dorst = 1 ] || exit $fail
t1=$(awk -F, 'NR==2{print $2+0}' "$RUNS/$C/riser_head_exit.csv")
[ -n "$t1" ] || { echo "FAIL restart: no exit in the continuous run"; exit 1; }
k=""; tk=""
while read s tm; do [ -f "$RUNS/$C/restart_step$s.dat" ] && { k=$s; tk=$tm; }; done < <(awk -F, -v t="$t1" 'NR>1&&$2+0<t+0{print $1,$2}' "$RUNS/$C/steps.csv")
R=RLR_$tag
$H/run_baseline.sh BURR_ISOTHERMAL_SS1_ROBUST $R ${WALL:-7200} "${O[@]}" "initial_u_file=''" "restart_file='$RUNS/$C/restart_step$k.dat'" > "$out/$R.log" 2>&1
bad=""
for f in riser_head_exit.csv bdf2_steps.csv front.csv riser_front.csv conservation.csv; do
  a=$(awk -F, -v k=$k 'NR>1&&$1>k' "$RUNS/$C/$f" | sha256sum); b=$(awk 'NR>1' "$RUNS/$R/$f" 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
a=$(awk -F, -v t="$tk" 'NR>1&&$1+0>t+1e-12' "$RUNS/$C/monitor.csv" | sha256sum); b=$(awk 'NR>1' "$RUNS/$R/monitor.csv" 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad monitor.csv"
cmp -s "$RUNS/$C/checkpoint.dat" "$RUNS/$R/checkpoint.dat" || bad="$bad checkpoint.dat"
if [ -z "$bad" ]; then echo "PASS restart after step $k (t = $tk s) across the exit at $t1 s: outputs and final checkpoint identical bit for bit"
else echo "FAIL restart after step $k (t = $tk s): differs in$bad"; fail=1; fi
exit $fail
