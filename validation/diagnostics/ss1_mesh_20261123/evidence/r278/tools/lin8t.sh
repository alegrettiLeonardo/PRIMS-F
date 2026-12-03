#!/bin/bash
# R27.8 frente D: regenera o lin.bin (mesmo binário, deck e estado estacionário de lin8.sh) e roda r278_top_boundary.py
# usage: lin8t.sh CASE MESH   (leve; o lin.bin é apagado ao fim: regenerável; forma modal em $sid.mode.csv)
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
c=$1; n=$2; SRC=
for d in $RES/r277/runs/C5_${c}_*; do [ -d $d ] && SRC=$d && break; done
export BIN=$RES/bin/prims_f_r277_c; L=$Q/linmap; id=L8_${c}_N$n; sid=L8T_${c}_N$n
[ -s $L/$id.ss.u ] || { echo "no steady state $id"; exit 2; }
PRIMS_LINEARIZATION_OUT=$L/$sid.lin.bin bash $T/rerun276.sh $SRC ${sid}_L time_dim=1.0 nodes=$n n_riser=$n \
  perturbation_amplitude=0.0 "initial_u_file='$L/$id.ss.u'" > /dev/null 2>&1
python3 $T8/r278_top_boundary.py $L/$sid.lin.bin JFULL $L/$sid.mode.csv | tee $L/$sid.top.txt
rm -f $L/$sid.lin.bin
