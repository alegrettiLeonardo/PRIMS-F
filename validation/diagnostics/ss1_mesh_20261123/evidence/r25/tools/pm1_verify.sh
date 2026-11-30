#!/bin/bash
# R25 P-1.1 verification (exit 1 on failure). Restore = R24 full bundle + R25 incremental bundle into an empty repo.
set -u; exec < /dev/null
A=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r25-20261127; B=$A/backup
B24=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r24-20261127/backup
R=~/Documentos/PRIMS-F; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; T=$RES/r25/restore_test
mkdir -p $RES/r25; L=$A/logs/verify-$(date +%Y%m%dT%H%M%S).log; fail=0
{
echo "== $(date -Is)"
(cd $B && sha256sum --quiet -c SHA256SUMS) && echo "OK R25 SHA256SUMS ($(wc -l < $B/SHA256SUMS) files)" || { echo FAIL SHA256SUMS; fail=1; }
(cd $B24 && sha256sum --quiet -c SHA256SUMS) && echo "OK R24 backup still verifies" || { echo "FAIL R24 backup"; fail=1; }
rm -rf $T 2>/dev/null; mkdir -p $T; git init -q --bare $T/repo.git
git -C $T/repo.git fetch -q $B24/prims-f-all-refs.bundle '+refs/*:refs/*' 2>&1 | tail -2
git -C $T/repo.git bundle verify $B/prims-f-r25-incremental.bundle 2>&1 | tail -1
git -C $T/repo.git fetch -q $B/prims-f-r25-incremental.bundle '+refs/*:refs/*' 2>&1 | tail -2
git -C $T/repo.git fsck --no-dangling > $T/fsck.log 2>&1 && echo "OK fsck of restored repository" || { echo "FAIL fsck"; tail -3 $T/fsck.log; fail=1; }
diff <(git -C $T/repo.git for-each-ref --format='%(objectname) %(refname)' | grep -v 'refs/remotes/origin/HEAD' | sort) <(grep -v 'refs/remotes/origin/HEAD' $B/refs.txt | sort) > $T/refdiff.txt && echo "OK restored refs == backed-up refs ($(wc -l < $B/refs.txt))" || { echo "FAIL restored refs differ: $(wc -l < $T/refdiff.txt) lines"; head -4 $T/refdiff.txt; fail=1; }
for c in ce88f12 39c461a 9046dd2 ba19070 f3717dd; do git -C $T/repo.git cat-file -e $c^{commit} 2>/dev/null && echo "OK commit $c restorable" || { echo "FAIL commit $c"; fail=1; }; done
for h in $(sed -n 's/^HEAD //p' $B/worktrees.txt | sort -u); do git -C $T/repo.git cat-file -e $h^{commit} 2>/dev/null || { echo "FAIL worktree HEAD $h"; fail=1; }; done; echo "worktree HEADs checked: $(sed -n 's/^HEAD //p' $B/worktrees.txt | sort -u | wc -l)"
a=$(git -C $T/repo.git archive ce88f12 scr/module_simulate_pipe_riser.f90 | tar -xO | sha256sum | cut -c1-16); b=$(git -C $R show ce88f12:scr/module_simulate_pipe_riser.f90 | sha256sum | cut -c1-16)
[ "$a" = "$b" ] && echo "OK module_simulate_pipe_riser.f90@ce88f12 restored sha $a" || { echo FAIL source; fail=1; }
cd $RES
tar -xzf $B/r25-essential.tar.gz --to-command='printf "%s  %s\n" "$(sha256sum | cut -d" " -f1)" "$TAR_FILENAME"' | sort -k2 > $T/restore_tar.sha
xargs -a $B/r25-essential.list -d '\n' sha256sum | sort -k2 > $T/source_tar.sha
diff -q $T/restore_tar.sha $T/source_tar.sha > /dev/null && echo "OK r25-essential: $(wc -l < $T/source_tar.sha) members identical to the sources" || { echo "FAIL r25-essential members differ"; fail=1; }
grep -c 'bin/prims_f_' $B/r25-essential.list | sed 's/^/binaries in backup: /'
echo "RESULT $([ $fail = 0 ] && echo PASS || echo FAIL)"
} 2>&1 | tee $L
exit $fail
