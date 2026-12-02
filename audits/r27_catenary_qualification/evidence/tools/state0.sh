#!/bin/bash
# R27 P-1 state survey (read-only)
W=~/Documentos/PRIMS-F-ss1-mesh-20261123
M=~/Documentos/PRIMS-F
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
echo "== date"; date -Is
echo "== disk"; df -h /mnt/c / | cat; df -i / | cat
echo "== mem"; free -m
echo "== procs"; pgrep -af 'prims_f|guard2|slot2|python3' | grep -v pgrep | head -20
echo "== worktree"; cd $W && git branch --show-current && git rev-parse HEAD && git status --porcelain | head -20 && git status --porcelain | wc -l
echo "== log"; git log --oneline -5
echo "== main"; git rev-parse main 2>/dev/null; git rev-parse origin/main 2>/dev/null; git log --oneline -3 main 2>/dev/null
echo "== remotes"; git remote -v
echo "== worktrees"; git worktree list | head -30
echo "== branches r27"; git branch --list '*r27*'
echo "== files"; ls $W | head -50
ls $W/AGENTS.md $W/CLAUDE.md $W/README* 2>&1
echo "== RES"; du -sh $RES/r26 2>/dev/null; ls $RES | head -40
echo "== guard"; ls $RES/r26/STOP* $RES/r26/*.pid 2>&1 | head
echo "== pagefile (via cmd)"; /mnt/c/Windows/System32/cmd.exe /c "dir /a C:\\pagefile.sys" 2>/dev/null | tr -d '\r' | grep -i pagefile
echo "== bins"; ls -la $W/build/ 2>/dev/null | head; ls $RES/bin 2>/dev/null | tail -10
