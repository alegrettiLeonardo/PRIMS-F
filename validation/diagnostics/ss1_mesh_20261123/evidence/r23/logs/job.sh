#!/bin/bash
# usage: job.sh BASELINE ID BASE_DECK overrides...   (binary BIN23)
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r23
bl=$1; id=$2; base=$3; shift 3
export BIN=${BIN23:?BIN23} RUNS=$Q/runs DECKS=$Q/decks WINDOW_S=${WINDOW_S:-3600} MIN_ADVANCE_S=${MIN_ADVANCE_S:-1e-5} BASE=$base NOTE="round 23 job $id ($bl)"
$D/baselines/run_baseline.sh $bl $id ${WALL:-86000} "$@" > $Q/logs/$id.log 2>&1
