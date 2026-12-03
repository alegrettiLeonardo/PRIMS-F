#!/bin/bash
# R27.8 P3.3: regenerate the linearization (lin.bin) from the EXISTING Newton steady state of lin8.sh (same binary,
# same deck, same steady state file) and run the left/right eigenvector analysis r278_modal_sens.py on J_FULL and J_LAG.
# usage: lin8s.sh CASE MESH   (light job; the lin.bin is deleted after the analysis: it is regenerable)
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
c=$1; n=$2; SRC=
for d in $RES/r277/runs/C5_${c}_*; do [ -d $d ] && SRC=$d && break; done
export BIN=$RES/bin/prims_f_r277_c; L=$Q/linmap; id=L8_${c}_N$n; sid=${SID:-L8S}_${c}_N$n
[ -s $L/$id.ss.u ] || { echo "no steady state $id"; exit 2; }
PRIMS_LINEARIZATION_OUT=$L/$sid.lin.bin bash $T/rerun276.sh $SRC ${sid}_L time_dim=1.0 nodes=$n n_riser=$n \
  perturbation_amplitude=0.0 "initial_u_file='$L/$id.ss.u'"
for op in JFULL JLAG; do
  python3 $T8/r278_modal_sens.py $L/$sid.$op.sens.json $L/$sid.lin.bin 4 $op
done
python3 $D/linear_spectrum.py $L/$sid.spec.json $L/$sid.lin.bin > $L/$sid.spec.txt 2>&1
cmp <(grep -v '"/home' $L/$sid.spec.json) <(grep -v '"/home' $L/$id.spec.json) && echo "spectrum identical to $id"
rm -f $L/$sid.lin.bin
