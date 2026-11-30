#!/bin/bash
# R26 P-1.1/P-1.2: incremental backup OUTSIDE the WSL VHDX on top of the verified R24 + R25 backups. Read-only on the
# sources, nothing deleted. Git: refs + bundle of objects not in earlier bundles (git refuses an empty bundle: then the
# refs are only recorded and the verify script proves they are restorable from R24+R25). Data: R25 files < 2 MB, all
# R25 restart/checkpoint/rejected states, R24 H2_F (interrupted N101 dt 0.03125, to be resumed in R26), binaries not
# yet saved, R25 decks/manifests, final scratch scripts.
set -u; exec < /dev/null
A=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r26-20261128; B=$A/backup
B25=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r25-20261127/backup
R=~/Documentos/PRIMS-F; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
SP=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad
[ -e $B/refs.txt ] && { echo "backup exists, refusing to overwrite"; exit 1; }
avail=$(df -m --output=avail /mnt/c | tail -1 | tr -d ' '); [ "$avail" -gt 8192 ] || { echo "ABORT C: ${avail} MB"; exit 3; }
mkdir -p $B/worktrees $A/logs
cd $R
git for-each-ref --format='%(objectname) %(refname)' > $B/refs.txt
git worktree list --porcelain > $B/worktrees.txt
# tips already contained in the R25 bundles
{ awk '{print $1}' $B25/refs.txt; git bundle list-heads $B25/prims-f-r25-final-commits.bundle | awk '{print $1}'; } | sort -u > $B/prev_tips.txt
if git bundle create $B/prims-f-r26-incremental.bundle --all --not $(cat $B/prev_tips.txt) > $B/bundle.log 2>&1; then echo "bundle created"; else echo "bundle: $(tail -1 $B/bundle.log)"; fi
for w in $(git worktree list | awk '{print $1}'); do
  n=$(git -C $w status --porcelain | wc -l); [ "$n" = 0 ] && continue; b=$(basename $w)
  git -C $w status --porcelain > $B/worktrees/$b.status.txt
  git -C $w diff HEAD > $B/worktrees/$b.uncommitted.diff
  git -C $w ls-files --others --exclude-standard -z | (cd $w && tar --null -T - -czf $B/worktrees/$b.untracked.tar.gz) 2>/dev/null
  echo "$b: HEAD $(git -C $w rev-parse --short HEAD) dirty $n" >> $B/worktrees/HEADS.txt
done
[ -f $B/worktrees/HEADS.txt ] && cat $B/worktrees/HEADS.txt || echo "all worktrees clean"
cd $RES
comm -23 <(ls bin/prims_f_* | sort) <(tar -tzf $B25/r25-essential.tar.gz | grep '^bin/prims_f_' | sort) > $B/new_binaries.list
{ find r25 -type f -size -2048k ! -path 'r25/restore_test/*'; find r25 -type f \( -name 'restart*.dat' -o -name checkpoint.dat -o -name last_rejected_state.dat \);
  find r24/runs/H2_F_N101_dt0.03125 r24/decks/H2_F_N101_dt0.03125.* -type f -size -2048k; cat $B/new_binaries.list; } | sort -u > $B/r26-essential.list
tar -czf $B/r26-essential.tar.gz -T $B/r26-essential.list
{ echo "# ldd prims_f_r25_final"; ldd bin/prims_f_r25_final; echo "# gfortran"; gfortran --version | head -1; python3 -c 'import numpy,mpmath;print("numpy",numpy.__version__,"mpmath",mpmath.__version__)'; uname -a; } > $B/toolchain.txt
tar -czf $B/scratchpad-r25-final.tar.gz -C $SP r25 --exclude='r25/montgomery_txt' --exclude='r25/bg_txt' 2>/dev/null
(cd $B && find . -type f ! -name SHA256SUMS -exec sha256sum {} \; | sort -k2 > SHA256SUMS)
du -sh $B | cut -f1; ls -la $B | awk 'NR>1{print $5, $9}'
echo "essential members: $(wc -l < $B/r26-essential.list); new binaries: $(wc -l < $B/new_binaries.list)"; cat $B/new_binaries.list
df -m --output=avail /mnt/c | tail -1
