#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; E=$W/validation/diagnostics/ss1_mesh_20261123/evidence/r25
find $E -type f -size +2M -printf '%s %p\n' | sort -rn | head -8 | awk '{printf "%.1f MB %s\n",$1/1e6,$2}'
echo "files named like thesis text:"; find $E -iname '*page_*' -o -iname '*montgomery*txt*' -o -iname 'ch3*' -o -iname 'sel1*' | head
ls $E/montgomery; ls $E/tools | wc -l
du -sh $E/* | sort -h | tail -8
cd $W && git status --short | head -10 && git status --short | wc -l
