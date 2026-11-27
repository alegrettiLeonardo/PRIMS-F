#!/bin/bash
# usage: rerun.sh SRC_RUN_DIR_OF_ANY_ROUND NEW_ID overrides...   (effective deck of SRC as base; binary BIN25)
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25
src=$1; id=$2; shift 2; deck=$(dirname $(dirname $src))/decks/$(basename $src).nml
export BIN=${BIN25:?BIN25} RUNS=$Q/runs DECKS=$Q/decks WINDOW_S=${WINDOW_S:-3600} MIN_ADVANCE_S=${MIN_ADVANCE_S:-1e-5} BASE=$deck NOTE="round 25 rerun of $src as $id"
$D/run_preflight.sh $id ${WALL:-86000} "$@" > $Q/logs/$id.log 2>&1
