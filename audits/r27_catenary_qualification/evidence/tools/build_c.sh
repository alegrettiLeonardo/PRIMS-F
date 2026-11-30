#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
cd $W; git diff --stat; echo "CR: $(git diff | grep -c $'\r')"
make -s > $Q/p1/build_r27c.log 2>&1; echo "release build rc=$?"; grep -B2 -A3 -i "error" $Q/p1/build_r27c.log | head -30
cp bin/prims_f $RES/bin/prims_f_r27c; sha256sum $RES/bin/prims_f_r27c | cut -c1-64
grep -i warning $Q/p1/build_r27c.log | grep -i "domain\|dom_\|wv\|jstar" | head
