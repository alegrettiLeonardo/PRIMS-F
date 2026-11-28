#!/bin/bash
# R26 P-1.2 verification (exit 1 on failure). Restore chain = R24 all-refs bundle + R25 incremental + R25 final-commits
# (+ R26 incremental if one was created) into an empty bare repo; every current ref must be restorable with its object.
set -u; exec < /dev/null
A=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r26-20261128; B=$A/backup
B25=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r25-20261127/backup
B24=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r24-20261127/backup
R=~/Documentos/PRIMS-F; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; T=$RES/r26/restore_test
mkdir -p $RES/r26; L=$A/logs/verify-$(date +%Y%m%dT%H%M%S).log; fail=0
{
echo "== $(date -Is)"
(cd $B && sha256sum --quiet -c SHA256SUMS) && echo "OK R26 SHA256SUMS ($(wc -l < $B/SHA256SUMS) files)" || { echo FAIL SHA256SUMS; fail=1; }
(cd $B25 && sha256sum --quiet -c SHA256SUMS && sha256sum --quiet -c SHA256SUMS.final) && echo "OK R25 backup still verifies" || { echo "FAIL R25 backup"; fail=1; }
(cd $B24 && sha256sum --quiet -c SHA256SUMS) && echo "OK R24 backup still verifies" || { echo "FAIL R24 backup"; fail=1; }
rm -rf $T 2>/dev/null; mkdir -p $T; git init -q --bare $T/repo.git
for b in $B24/prims-f-all-refs.bundle $B25/prims-f-r25-incremental.bundle $B25/prims-f-r25-final-commits.bundle $B/prims-f-r26-incremental.bundle; do
  [ -f $b ] || continue; git -C $T/repo.git fetch -q $b '+refs/*:refs/bk/'$(basename $b .bundle)'/*' 2>&1 | tail -1; done
git -C $T/repo.git fsck --no-dangling > $T/fsck.log 2>&1 && echo "OK fsck of restored repository" || { echo "FAIL fsck"; tail -3 $T/fsck.log; fail=1; }
miss=0; while read -r sha ref; do git -C $T/repo.git cat-file -e $sha 2>/dev/null || { echo "MISSING $sha $ref"; miss=$((miss+1)); }; done < $B/refs.txt
[ $miss = 0 ] && echo "OK every current ref object restorable ($(wc -l < $B/refs.txt) refs)" || { echo "FAIL $miss refs not restorable"; fail=1; }
for h in $(sed -n 's/^HEAD //p' $B/worktrees.txt | sort -u); do git -C $T/repo.git cat-file -e $h^{commit} 2>/dev/null || { echo "FAIL worktree HEAD $h"; fail=1; }; done; echo "worktree HEADs checked: $(sed -n 's/^HEAD //p' $B/worktrees.txt | sort -u | wc -l)"
for c in b2bbd69 52c2936 ce88f12 f3717dd; do git -C $T/repo.git cat-file -e $c^{commit} 2>/dev/null && echo "OK commit $c restorable" || { echo "FAIL commit $c"; fail=1; }; done
a=$(git -C $T/repo.git cat-file -p b2bbd69:scr/module_simulate_pipe_riser.f90 2>/dev/null | sha256sum | cut -c1-16); b=$(git -C $R show b2bbd69:scr/module_simulate_pipe_riser.f90 | sha256sum | cut -c1-16)
[ "$a" = "$b" ] && echo "OK module_simulate_pipe_riser.f90@b2bbd69 restored sha $a" || { echo FAIL source; fail=1; }
cd $RES
tar -xzf $B/r26-essential.tar.gz --to-command='printf "%s  %s\n" "$(sha256sum | cut -d" " -f1)" "$TAR_FILENAME"' | sort -k2 > $T/restore_tar.sha
xargs -a $B/r26-essential.list -d '\n' sha256sum | sort -k2 > $T/source_tar.sha
diff -q $T/restore_tar.sha $T/source_tar.sha > /dev/null && echo "OK r26-essential: $(wc -l < $T/source_tar.sha) members identical to the sources" || { echo "FAIL r26-essential members differ"; fail=1; }
echo "RESULT $([ $fail = 0 ] && echo PASS || echo FAIL)"
} 2>&1 | tee $L
exit $fail
