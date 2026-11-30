#!/bin/bash
# usage: t4c06.sh BINTAG ID [extra overrides]   - T4C06 fixture, V6 + SHI_PROFILE + GAS_RESERVOIR, +20 s
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272; tag=$1; id=$2; shift 2
export G27=$Q/guard OMP_NUM_THREADS=1 RUNS272=$Q/runs BIN272=$RES/bin/prims_f_r272_$tag
cd $Q; rm -rf runs/$id decks/$id.*
WALL=1800 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $Q/runs/X_T4C06_C110S $id "$@"
grep -E "^status|reached|termination|outlet_kinematic|accepted_steps|rejected_steps|mass_balance_max" $Q/runs/$id/run_status.txt | tr '\n' ' '; echo
