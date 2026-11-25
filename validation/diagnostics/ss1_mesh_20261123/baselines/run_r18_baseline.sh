#!/bin/bash
# usage: BIN=... RUNS=... DECKS=... BASE=deck.nml run_r18_baseline.sh RUN_ID WALL_S [extra overrides...]
# Runs a deck with the frozen option set R18_SS1_BASELINE through run_preflight.sh (manifest, code SHA,
# binary hash, exclusive directory). Extra overrides (time_dim, dt_max_s, ...) come after the baseline ones.
set -u
H=$(cd "$(dirname "$0")" && pwd)
id=$1; wall=$2; shift 2
mapfile -t O < <(grep -v '^#' $H/R18_SS1_BASELINE.overrides | grep -v '^ *$')
exec $H/../run_preflight.sh $id $wall "${O[@]}" "$@"
