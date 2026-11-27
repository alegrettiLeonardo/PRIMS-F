#!/bin/bash
# build the solver in the worktree; usage: build25.sh TAG  -> RES/bin/prims_f_r25<TAG> (refuses to overwrite)
set -u; exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; tag=$1
cd $W
out=$RES/bin/prims_f_r25$tag; [ -e $out ] && { echo "exists: $out"; exit 1; }
make -s 2>&1 | grep -v -E '^\s*$' | grep -i -E 'error|warning: .*(uninit|unused var)|Error' | head -40
rc=${PIPESTATUS[0]}
ls -la bin/prims_f 2>/dev/null
[ "$rc" = 0 ] || { echo "make rc=$rc"; make 2>&1 | grep -B2 -A6 -i 'error' | head -60; exit 2; }
cp bin/prims_f $out && sha256sum $out
git status --short | head
