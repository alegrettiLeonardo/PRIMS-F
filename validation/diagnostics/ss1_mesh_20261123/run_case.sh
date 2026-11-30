#!/bin/bash
# Run one SS1 case derived from the round-6 T1+LIQUID_BRIDGE+IMPLICIT deck.
# Usage: run_case.sh NAME MAX_WALL_S key=value [key=value ...]
# RES (default ~/Documentos/PRIMS-F-ss1-mesh-results-20261123) holds decks and runs;
# BIN (default $RES/bin/prims_f_cf746ef) is the frozen binary.
set -u
W=$(cd "$(dirname "$0")/../../.." && pwd)
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
BIN=${BIN:-$RES/bin/prims_f_cf746ef}
BASE=$W/validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/T95_dt0.125_j2/T95_dt0.125_j2.nml
name=$1; wall=$2; shift 2
mkdir -p $RES/decks $RES/runs
run=$RES/runs/$name
[ -e $run ] && { echo "refuse: $run exists"; exit 2; }
python3 $W/validation/diagnostics/ss1_mesh_20261123/make_deck.py $BASE $RES/decks/$name.nml \
  "regime='$name'" "out_dir='$run'" "$@"
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
python3 $W/validation/diagnostics/junction_constitutive/run_guarded.py $BIN $RES/decks/$name.nml $run \
  --max-wall-s $wall --window-s 1800 --min-advance-s 1e-3 > $RES/runs/$name.guard.log 2>&1
echo "$name done: $(grep -h termination_reason $run/run_status.txt 2>/dev/null) t=$(grep -h reached_time_s $run/run_status.txt 2>/dev/null)"
