#!/bin/bash
# R25 P-1.1/P-1.3: backup OUTSIDE the WSL VHDX (Windows NTFS, C:). Read-only on the sources. No deletion anywhere.
#  - Git: incremental bundle on top of the verified R24 bundle (prerequisites = R24 refs) + refs/worktree state
#  - R24: all files < 2 MB, all restart/checkpoint/rejected states; R19-R22 states; ALL solver binaries
#  - toolchain record (ldd + package versions): bitwise reproducibility of the raw CSVs depends on it
#  - classified inventory of the unprotected raw CSVs R19-R24
set -u; exec < /dev/null
A=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r25-20261127; B=$A/backup
B24=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r24-20261127/backup
R=~/Documentos/PRIMS-F; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
SP=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad
[ -e $B/prims-f-r25-incremental.bundle ] && { echo "backup exists, refusing to overwrite"; exit 1; }
avail=$(df -m --output=avail /mnt/c | tail -1 | tr -d ' '); [ "$avail" -gt 8192 ] || { echo "ABORT C: ${avail} MB"; exit 3; }
mkdir -p $B/worktrees $A/logs
cd $R
git bundle create $B/prims-f-r25-incremental.bundle --all --not $(awk '{print $1}' $B24/refs.txt | sort -u) 2>&1 | tail -1
git for-each-ref --format='%(objectname) %(refname)' > $B/refs.txt
git worktree list --porcelain > $B/worktrees.txt
for w in $(git worktree list | awk '{print $1}'); do
  n=$(git -C $w status --porcelain | wc -l); [ "$n" = 0 ] && continue; b=$(basename $w)
  git -C $w status --porcelain > $B/worktrees/$b.status.txt
  git -C $w diff HEAD > $B/worktrees/$b.uncommitted.diff
  git -C $w ls-files --others --exclude-standard -z | (cd $w && tar --null -T - -czf $B/worktrees/$b.untracked.tar.gz) 2>/dev/null
  echo "$b: HEAD $(git -C $w rev-parse --short HEAD)" >> $B/worktrees/HEADS.txt
done
cd $RES
{ find r24 -type f -size -2048k ! -path 'r24/restore_test/*'; find r19 r20 r21 r22 r24 -type f \( -name 'restart*.dat' -o -name checkpoint.dat -o -name last_rejected_state.dat \);
  ls bin/prims_f_* | cat; } | sort -u > $B/r25-essential.list
tar -czf $B/r25-essential.tar.gz -T $B/r25-essential.list
# toolchain record
{ echo "# ldd prims_f_r24_final"; ldd bin/prims_f_r24_final; echo "# packages"; dpkg-query -W -f='${Package} ${Version}\n' 'libgfortran*' 'liblapack*' 'libblas*' 'libopenblas*' 'gfortran*' 'libc6' 'libquadmath*' 2>/dev/null
  echo "# gfortran"; gfortran --version | head -1; uname -a; } > $B/toolchain.txt
# classified inventory of unprotected raw files (> 2 MB, not states)
find r19 r20 r21 r22 r23 r24 -type f -size +2047k ! -name 'restart*.dat' ! -name checkpoint.dat ! -name last_rejected_state.dat -printf '%s\t%p\n' | sort -k2 |
 awk -F'\t' '{f=$2; c="REPRODUCIBLE_RERUN"; if (f ~ /\.pack$|restore_test/) c="REDUNDANT_COPY"; else if (f ~ /\/(monitor|equipment)\.csv$/) c="REPRODUCIBLE_RERUN;REPORT_INPUT(compressed copy in evidence for key runs)";
   print $1 "\t" c "\t" f}' > $B/UNPROTECTED_RAW_r19_r24.tsv
awk -F'\t' '{split($3,p,"/"); k=p[1]; s[k]+=$1; n[k]++}END{for(k in s) printf "%s\t%d files\t%.2f GB\n", k, n[k], s[k]/1073741824}' $B/UNPROTECTED_RAW_r19_r24.tsv | sort > $B/UNPROTECTED_RAW_summary.txt
tar -czf $B/scratchpad-r24-r25.tar.gz -C $SP r24 r25 --exclude='r25/montgomery_txt' 2>/dev/null
sha256sum /mnt/c/Users/leonardoab/Downloads/Montgomery_Thesis_2002.pdf > $B/reference_pdfs_r25.sha256
(cd $B && find . -type f ! -name SHA256SUMS -exec sha256sum {} \; | sort -k2 > SHA256SUMS)
du -sh $B | cut -f1; ls -la $B | awk 'NR>1{print $5, $9}'
echo "essential members: $(wc -l < $B/r25-essential.list)"; cat $B/UNPROTECTED_RAW_summary.txt
df -m --output=avail /mnt/c | tail -1
