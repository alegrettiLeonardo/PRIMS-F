#!/bin/bash
# usage: BIN=... RUNS=... DECKS=... BASE=deck.nml run_baseline.sh NAME RUN_ID WALL_S [extra overrides...]
# Runs a deck with the frozen option set baselines/NAME.overrides (R21_SS1_BASELINE, BURR_ISOTHERMAL_SS1_BASELINE,
# ...) through run_preflight.sh (manifest, code SHA, binary hash, exclusive directory). Extra overrides follow.
set -u
H=$(cd "$(dirname "$0")" && pwd)
name=$1; id=$2; wall=$3; shift 3
[ -f "$H/$name.overrides" ] || { echo "unknown baseline $name"; exit 2; }
mapfile -t O < <(grep -v '^#' "$H/$name.overrides" | grep -v '^ *$')
exec $H/../run_preflight.sh $id $wall "${O[@]}" "$@"
