#!/bin/bash
# R27.6: reference-binary check of the GFH_T3C05 regression pair (r274 reference produced by prims_f_r274_a, an
# intermediate R27.4 binary; the R27.4 final commit 1adae47 builds prims_f_r274_d). Runs after q6.
exec < /dev/null
T=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools
. $T/env276.sh
while [ ! -f $Q/logs/q6.DONE ]; do sleep 30; done
bash $T/qreg276.sh $RES/bin/prims_f_r274_d d274 r274/runs/X_T3C05_GFH:QR_d274_GFH_T3C05
O=$Q/logs/q7.log; a=$Q/runs/QR_d274_GFH_T3C05; b=$Q/runs/QR_i_GFH_T3C05; bad=""
for f in $(cd $a && ls *.csv *.dat); do cmp -s $a/$f $b/$f || bad="$bad $f"; done
echo "$(date +%T) prims_f_r274_d (1adae47) vs prims_f_r275_i (f6309fa) on GFH_T3C05: ${bad:-ALL CSV/DAT IDENTICAL}" >> $O
date > $Q/logs/q7.DONE
