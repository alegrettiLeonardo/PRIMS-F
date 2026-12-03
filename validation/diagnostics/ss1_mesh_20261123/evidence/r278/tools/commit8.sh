#!/bin/bash
# R27.8: commit helper. usage: commit8.sh MSGFILE path [path...]  (message file in LF; trailer included in the file)
set -e
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123
msg=$1; shift
sed -i 's/\r$//' "$msg"
git add -- "$@"
git diff --cached --check
git commit -q -F "$msg"
git log --oneline -1
