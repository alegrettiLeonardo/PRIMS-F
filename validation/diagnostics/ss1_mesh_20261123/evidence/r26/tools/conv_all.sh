#!/bin/bash
# P3 full convergence table: R26 runs + the R24 reference levels (same metric r26_conv.py)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis
ls -d $RES/r24/runs/H2_* $RES/r24/runs/S3_* 2>/dev/null | xargs -n1 basename | tr '\n' ' '; echo
P=""
for d in $Q/runs/P3T_* $Q/runs/G26_* $Q/runs/G26X_* $RES/r24/runs/H2_F_N101 $RES/r24/runs/H2_F_N51 $RES/r24/runs/H2_F_N201 $RES/r24/runs/S3_H_N101 $RES/r24/runs/S3_H_N201 $RES/r24/runs/S3_H_N51; do
  [ -f $d/run_status.txt ] && P="$P $(basename $d)=$d"
done
cd $A && nice python3 r26_conv.py $A/conv_all.json 250 $P > $A/conv_all.txt 2>&1; cat $A/conv_all.txt
for d in $RES/r24/runs/H2_F_N101 $RES/r24/runs/S3_H_N101 $RES/r24/runs/S3_H_N201; do [ -d $d ] && grep -a -h -E '^(time_scheme|spatial_order|reconstruction|dt_max_s|nodes)' $d/run_metadata.txt 2>/dev/null | tr '\n' ' '; echo " <- $(basename $d)"; done
