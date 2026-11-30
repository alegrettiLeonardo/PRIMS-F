#!/bin/bash
# R25 P-1: read-only size estimate for the backup and raw-data inventory
set -u; exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; cd $RES
echo "== RES total"; du -sh $RES 2>/dev/null | cut -f1
for d in r19 r20 r21 r22 r23 r24; do [ -d $d ] || continue
  small=$(find $d -type f -size -2048k -printf '%s\n' | awk '{s+=$1}END{printf "%.0f", s/1048576}')
  st=$(find $d -type f \( -name 'restart*.dat' -o -name checkpoint.dat -o -name last_rejected_state.dat \) -printf '%s\n' | awk '{s+=$1;n++}END{printf "%d files %.0f MB", n, s/1048576}')
  big=$(find $d -type f -size +2047k ! -name 'restart*.dat' ! -name checkpoint.dat ! -name last_rejected_state.dat -printf '%s\n' | awk '{s+=$1;n++}END{printf "%d files %.2f GB", n, s/1073741824}')
  echo "$d: small(<2MB) ${small} MB | states $st | big raw $big"
done
echo "== big raw by file name (r19-r24)"
find r19 r20 r21 r22 r23 r24 -type f -size +2047k ! -name 'restart*.dat' ! -name checkpoint.dat ! -name last_rejected_state.dat -printf '%f %s\n' 2>/dev/null | awk '{n[$1]++; s[$1]+=$2}END{for(k in n) printf "%-32s %5d files %7.2f GB\n", k, n[k], s[k]/1073741824}' | sort -k4 -nr | head -12
echo "== binaries"; ls -la bin/ | awk 'NR>1{print $5, $9}' | tail -30
P=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts
ls $P/disk-cleanup-r23-20261126/primsf-safety-copy/ 2>/dev/null | head; ls $P/primsf-r24-20261127/backup/
du -sh $P/primsf-r24-20261127/backup $P/disk-cleanup-r23-20261126/primsf-safety-copy 2>/dev/null
cd ~/Documentos/PRIMS-F && git count-objects -vH | grep -E 'size-pack|size:'; git worktree list | wc -l
