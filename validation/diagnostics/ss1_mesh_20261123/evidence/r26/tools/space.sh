#!/bin/bash
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
df -BM /mnt/c | tail -1; df -BM / | tail -1
stat -c %s "/mnt/c/Users/leonardoab/AppData/Local/wsl/{f05b2a5a-4ddc-4f93-8204-2d4dc7a38740}/ext4.vhdx" | awk '{print "VHDX MB", int($1/1048576)}'
du -sm $RES/r26 $RES/r26/runs $RES/r26/linmap $RES/r26/analysis 2>/dev/null
tail -1 $RES/r26/guard/samples.tsv | cut -f1-8
awk -F'\t' 'NR>1{print $2}' $RES/r26/guard/samples.tsv | sort -n | head -1 | sed 's/^/min C_avail MB in samples: /'
