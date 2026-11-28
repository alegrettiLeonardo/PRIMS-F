#!/bin/bash
# R26 harvest: stitch guard-killed runs with their checkpoint resumes, classify finished map/case runs (frozen
# criteria), P3/P1.6/GAS convergence metrics, linear-map summary
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cmp -s $S/r26_classify.py $A/r26_classify.py || echo "WARNING: classifier source differs from the frozen copy (not copied)"
cp $S/r26_conv.py $S/r26_stitch.py $A/ 2>/dev/null
fin() { for d in "$@"; do [ -f $d/run_status.txt ] && echo $d; done; }
mkdir -p $A/stitched
for r in $(fin $Q/runs/*_R); do b=${r%_R}; o=$A/stitched/$(basename $b)
  [ -f $o/STITCH.txt ] && [ $o/STITCH.txt -nt $r/run_status.txt ] || python3 $A/r26_stitch.py $b $r $o > /dev/null; done
cd $A
M=$(fin $(ls -d $Q/runs/M26*_T* | grep -v '_R$') $A/stitched/M26*_T*); [ -n "$M" ] && nice python3 r26_classify.py $A/map_class.json $M > $A/map_class.txt 2>&1
echo "== map classification ($(echo $M | wc -w) finished)"; cat $A/map_class.txt
P=""; for d in $(fin $(ls -d $Q/runs/P3T_* $Q/runs/P3S_* $Q/runs/G26_* $Q/runs/G26X_* $Q/runs/P16N_* 2>/dev/null | grep -v '_R$') $A/stitched/P3T_* $A/stitched/G26_*); do P="$P $(basename $d)=$d"; done
[ -n "$P" ] && nice python3 r26_conv.py $A/conv_r26.json 250 $P > $A/conv_r26.txt 2>&1
echo "== conv"; cat $A/conv_r26.txt
L=$Q/linmap; echo "== linmap $(grep -c 'ss=' $L/progress.txt 2>/dev/null) points"; tail -3 $L/progress.txt 2>/dev/null | cut -c1-160
