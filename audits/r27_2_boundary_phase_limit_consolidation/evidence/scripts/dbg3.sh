#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272
T=$Q/build_dbg3; rm -rf $T; mkdir -p $T; cp -r $W/scr $W/Makefile $T/
python3 - $T/scr/module_simulate_pipe_riser.f90 <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old = "            if(cp/=0.or.c2bc/=0)then\n              call failure(3090,i,'BOUNDARY_JAC');return\n"
new = "            if(cp/=0.or.c2bc/=0)then\n              write(0,'(a,4i6,es12.4,3es24.16)')'DBGF forward ',q,i,cp,c2bc,h,U(i,:)\n              call failure(3090,i,'BOUNDARY_JAC');return\n"
assert s.count(old) == 1; s = s.replace(old, new)
old = "          if(fd_attempt>10.or.h<=32*epsilon(1._wp)*max(abs(U(i,k)),1e-8_wp))then\n            call failure(3090,i,'BOUNDARY_JAC');return\n"
new = "          if(fd_attempt>10.or.h<=32*epsilon(1._wp)*max(abs(U(i,k)),1e-8_wp))then\n            write(0,'(a,5i6,es12.4,3es24.16)')'DBGF centred ',q,i,k,cp,cm,h,U(i,:)\n            call failure(3090,i,'BOUNDARY_JAC');return\n"
assert s.count(old) == 1; s = s.replace(old, new)
open(p, 'w').write(s)
PY
cd $T && nice -n 5 make -s > build.log 2>&1 && cp bin/prims_f $RES/bin/prims_f_r272_dbg3 && echo built
bash /mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r272/t4c06.sh dbg3 DBG4 "time_dim=96.32"
grep -h "DBGF" $Q/runs/DBG4.stdout | sort | uniq -c | tail -6 | cut -c1-220
