#!/bin/bash
# Round 13 P0.4: the only launcher of new runs. Preflight first (manifest, intended vs
# effective, overwrite risk), verification again right before the launch, guarded run, and
# the manifest copied into the run directory.
#
# Usage: run_preflight.sh RUN_ID MAX_WALL_S key=value [key=value ...]
# Environment: RES (results root), BIN (solver), BASE (base deck), RUNS / DECKS (default
# $RES/runs, $RES/decks), NOTE (free text for the manifest), WINDOW_S / MIN_ADVANCE_S
# (operational stop of run_guarded.py: no physical advance of MIN_ADVANCE_S within WINDOW_S).
set -u
W=$(cd "$(dirname "$0")/../../.." && pwd)
D=$W/validation/diagnostics/ss1_mesh_20261123
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
BIN=${BIN:?BIN (solver binary) must be set}
BASE=${BASE:-$W/validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/T95_dt0.125_j2/T95_dt0.125_j2.nml}
RUNS=${RUNS:-$RES/runs}; DECKS=${DECKS:-$RES/decks}
name=$1; wall=$2; shift 2
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
mkdir -p "$RUNS" "$DECKS"
python3 $D/preflight.py --bin "$BIN" --base "$BASE" --id "$name" --runs-dir "$RUNS" --decks-dir "$DECKS" \
  --note "${NOTE:-}" "$@" || { echo "$name: preflight failed, nothing launched"; exit 3; }
man=$DECKS/$name.manifest.json
python3 $D/preflight.py --verify "$man" || { echo "$name: manifest verification failed, nothing launched"; exit 3; }
export PRIMS_REFUSE_EXISTING_OUT=1
python3 $W/validation/diagnostics/junction_constitutive/run_guarded.py "$BIN" "$DECKS/$name.nml" "$RUNS/$name" \
  --max-wall-s "$wall" --window-s "${WINDOW_S:-1800}" --min-advance-s "${MIN_ADVANCE_S:-1e-3}" > "$RUNS/$name.guard.log" 2>&1
cp "$man" "$RUNS/$name/MANIFEST.json" 2>/dev/null
echo "$name done: $(grep -h termination_reason "$RUNS/$name/run_status.txt" 2>/dev/null) t=$(grep -h reached_time_s "$RUNS/$name/run_status.txt" 2>/dev/null)"
