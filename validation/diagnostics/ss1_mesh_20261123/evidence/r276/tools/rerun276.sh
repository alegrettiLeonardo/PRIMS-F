#!/bin/bash
# usage: rerun276.sh SRC_RUN_DIR NEW_ID overrides...   (effective deck of SRC as base; binary $BIN)
# Same as r275/tools/rerun275.sh; goes through run_preflight.sh (manifest + guarded run).
. $(dirname $0)/env276.sh
src=$1; id=$2; shift 2; deck=$(dirname $(dirname $src))/decks/$(basename $src).nml
[ -f "$deck" ] || { echo "no deck $deck"; exit 2; }
export BIN=${BIN:?BIN must be set} RUNS=$Q/runs DECKS=$Q/decks WINDOW_S=${WINDOW_S:-3600} MIN_ADVANCE_S=${MIN_ADVANCE_S:-1e-5} \
  BASE=$deck NOTE="round 27.6 rerun of $src as $id"
$D/run_preflight.sh $id ${WALL:-86000} "$@" > $Q/logs/$id.log 2>&1
