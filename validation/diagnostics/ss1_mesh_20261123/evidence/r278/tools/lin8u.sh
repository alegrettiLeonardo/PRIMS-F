#!/bin/bash
# R27.8: same as lin8t.sh but with a fresh run id (L8U_<case>_N<mesh>_L) so the preflight does not refuse because the
# frente-D run directory L8T_*_L of 2026-12-03 exists. Same binary (prims_f_r277_c), deck (C5_<case>_*) and steady
# state ($L/L8_<case>_N<mesh>.ss.u) as lin8t.sh; outputs $L/L8T_<case>_N<mesh>.{top.txt,mode.csv} (regenerated: the
# q22 call of lin8t.sh truncated the 2026-12-03 top.txt files through tee after its preflight refusal).
# usage: lin8u.sh CASE MESH
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
c=$1; n=$2; SRC=
for d in $RES/r277/runs/C5_${c}_*; do [ -d $d ] && SRC=$d && break; done
export BIN=$RES/bin/prims_f_r277_c; L=$Q/linmap; id=L8_${c}_N$n; sid=L8T_${c}_N$n; rid=L8U_${c}_N${n}_L
[ -s $L/$id.ss.u ] || { echo "no steady state $id"; exit 2; }
PRIMS_LINEARIZATION_OUT=$L/$sid.lin.bin bash $T/rerun276.sh $SRC $rid time_dim=1.0 nodes=$n n_riser=$n \
  perturbation_amplitude=0.0 "initial_u_file='$L/$id.ss.u'" > /dev/null 2>&1
[ -s $L/$sid.lin.bin ] || { echo "$sid: no lin.bin (see $Q/logs/$rid.log)"; exit 3; }
python3 $T8/r278_top_boundary.py $L/$sid.lin.bin JFULL $L/$sid.mode.csv > $L/$sid.top.txt && cat $L/$sid.top.txt
rm -f $L/$sid.lin.bin
