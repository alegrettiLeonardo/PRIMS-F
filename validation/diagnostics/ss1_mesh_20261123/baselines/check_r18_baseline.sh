#!/bin/bash
# usage: BIN=/path/to/prims_f check_r18_baseline.sh OUT_DIR
# Regression of the frozen option set R18_SS1_BASELINE: SS1 case, N51, backward Euler, 130 s (first
# seal, liquid front with crossings in both directions, gas penetration with the tracked riser head,
# second seal). The run goes through run_preflight.sh (manifest, binary hash, exclusive directory)
# and the solver outputs are compared bit for bit (sha256) with R18_SS1_BASELINE_N51_130s.sha256.
# A new binary may add lines to run_status.txt; it must not change any of the hashed files.
set -u
H=$(cd "$(dirname "$0")" && pwd)
out=${1:?output directory}; mkdir -p "$out"
id=R18BASE_N51_130s_$(date +%Y%m%dT%H%M%S)
export BIN=${BIN:?BIN (solver binary) must be set} RUNS=$out/runs DECKS=$out/decks BASE=$H/fixtures/BEN_N51_dt0.125.nml
export NOTE="regression of R18_SS1_BASELINE" WINDOW_S=${WINDOW_S:-3600} MIN_ADVANCE_S=${MIN_ADVANCE_S:-1e-5}
$H/run_r18_baseline.sh $id ${WALL:-7200} time_dim=130.0 "initial_u_file='$H/fixtures/U_BEN_N51_dp250.txt'" > "$out/$id.log" 2>&1
cd "$out/runs/$id" 2>/dev/null || { echo "FAIL: run directory missing (see $out/$id.log)"; exit 2; }
grep -h -E '^status=|^termination_reason=' run_status.txt | tr '\n' ' '; echo
if sha256sum -c --quiet "$H/R18_SS1_BASELINE_N51_130s.sha256"; then
  echo "PASS R18_SS1_BASELINE N51 130 s: 9 solver outputs identical bit for bit"
else
  echo "FAIL R18_SS1_BASELINE N51 130 s"; exit 1
fi
