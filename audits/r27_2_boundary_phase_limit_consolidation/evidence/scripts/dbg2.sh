#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272
T=$Q/build_dbg2; rm -rf $T; mkdir -p $T; cp -r $W/scr $W/Makefile $T/
python3 - $T/scr/module_simulate_pipe_riser.f90 <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old = "            call bflux(up,q,plus,cp)\n            call bflux(um,q,minus,cm)\n"
new = old + "            write(0,'(a,3i6,i3,es12.4,3es24.16,l2,i4)')'DBGJ ',cp,cm,c2bc,k,h,U(i,:),head_cell==hi.and.outlet_trace_on,head_cell\n"
assert s.count(old) == 1; s = s.replace(old, new)
open(p, 'w').write(s)
PY
cd $T && nice -n 5 make -s > build.log 2>&1 && cp bin/prims_f $RES/bin/prims_f_r272_dbg2 && echo built
bash /mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r272/t4c06.sh dbg2 DBG3 "time_dim=96.32"
grep -h "DBGJ" $Q/runs/DBG3.stdout | awk '$2!=0 || $3!=0' | tail -12 | cut -c1-220
grep -c "DBGJ" $Q/runs/DBG3.stdout
