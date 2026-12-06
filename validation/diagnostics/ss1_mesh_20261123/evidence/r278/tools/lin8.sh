#!/bin/bash
# R27.8 P3.2: discrete steady state (Newton on L(U) = 0, PRIMS_STEADY_NEWTON_OUT) and linearization of the semi-discrete
# operator around it (PRIMS_LINEARIZATION_OUT; J_LAG and J_FULL by finite differences, as R26 lin_map.sh), with the
# R27.4-qualified option set Z of the R27.7 control decks (closure FIXED, stratified pipe). Light job (short solver
# invocations), run alongside the single heavy run as in R26.
# usage: lin8.sh CASE (T4C20 ...) MESH (51|101) [SRC_RUN_DIR]
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
c=$1; n=$2; SRC=${3:-}
# default source: the R27.7 control run (option set Z); a glob over r26/ and r277/ together sorts r26/ first
[ -n "$SRC" ] || for d in $RES/r277/runs/C5_${c}_*; do [ -d $d ] && SRC=$d && break; done
[ -n "$SRC" ] || { echo "no C5 source for $c"; exit 2; }
export BIN=${BIN:-$RES/bin/prims_f_r277_c}; L=$Q/linmap; mkdir -p $L; id=L8_${c}_N$n
ov=(time_dim=1.0 nodes=$n n_riser=$n perturbation_amplitude=0.0)
[ -s $L/$id.ss.u ] || PRIMS_STEADY_NEWTON_OUT=$L/$id.ss.u bash $T/rerun276.sh $SRC ${id}_S "${ov[@]}" "initial_u_file=''"
if [ -s $L/$id.ss.u ]; then
  PRIMS_LINEARIZATION_OUT=$L/$id.lin.bin bash $T/rerun276.sh $SRC ${id}_L "${ov[@]}" "initial_u_file='$L/$id.ss.u'"
  [ -s $L/$id.lin.bin ] && python3 $D/linear_spectrum.py $L/$id.spec.json $L/$id.lin.bin > $L/$id.spec.txt 2>&1
fi
echo "$(date +%T) $id src=$(basename $SRC) ss=$( [ -s $L/$id.ss.u ] && echo ok || echo FAIL ) $(grep -m1 'JFULL' $L/$id.spec.txt 2>/dev/null)" >> $L/progress.txt
