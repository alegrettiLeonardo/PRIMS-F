#!/bin/bash
# R27 P-1.4: create isolated branch from synced main (main df7f201 == merge of PR #6, tree == d8b8afc)
set -e
W=~/Documentos/PRIMS-F-ss1-mesh-20261123
cd $W
git status --porcelain | wc -l
git merge-base --is-ancestor d8b8afc origin/main && echo "d8b8afc is ancestor of origin/main"
git diff --quiet d8b8afc origin/main && echo "tree(d8b8afc) == tree(origin/main)"
git switch -c feature/r27-catenary-qualification-20261130 origin/main
git branch --show-current; git rev-parse HEAD
git log --oneline -3
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
echo "== sizes"
du -sh $RES/r26/decks $RES/fixtures $RES/r26/runs $RES/bin 2>/dev/null
ls $RES/r26 | head -60
which valgrind gfortran gcc python3; gfortran --version | head -1
