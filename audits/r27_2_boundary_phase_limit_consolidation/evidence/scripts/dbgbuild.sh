#!/bin/bash
# diagnostic build (NOT committed): prints the status sources of the outlet boundary flux
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272
T=$Q/build_dbg1; rm -rf $T; mkdir -p $T; cp -r $W/scr $W/Makefile $T/
python3 - $T/scr/module_boundary_conditions.f90 <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old = "      call kinematic_reservoir(alpha,rhol,rhog,ul,ug,p,pip,angle,cfg,trim(cfg%outlet_backflow)=='GAS_RESERVOIR', &\n        state,F,status)\n      if(status/=0)return\n"
new = old.replace("      if(status/=0)return\n", "      if(status/=0)then\n        write(0,'(a,i0,6es24.16)')'DBG kinematic status ',status,alpha,rhol,rhog,ul,ug,p\n        return\n      endif\n")
assert old in s; s = s.replace(old, new)
old2 = "        cfg%tol,cfg%tola,cfg%maxit,alpha,rhol,rhog,pcheck,ul,ug,phase,status=status,closure_id=model)\n      endif\n      if(status/=0)return\n"
new2 = old2.replace("      if(status/=0)return\n", "      if(status/=0)then\n        write(0,'(a,i0,4es24.16)')'DBG outlet candidate recovery status ',status,state,alpha\n        return\n      endif\n")
assert old2 in s; s = s.replace(old2, new2)
s = s.replace("    if(.not.all(ieee_is_finite(F)).or..not.all(ieee_is_finite(state)))then\n      F=ieee_value(0.0_wp,ieee_quiet_nan);status=102;return\n    endif\n",
              "    if(.not.all(ieee_is_finite(F)).or..not.all(ieee_is_finite(state)))then\n      write(0,'(a,6es24.16)')'DBG nonfinite candidate ',F,state\n      F=ieee_value(0.0_wp,ieee_quiet_nan);status=102;return\n    endif\n", 1)
open(p, 'w').write(s)
PY
cd $T && nice -n 5 make -s > build.log 2>&1 && cp bin/prims_f $RES/bin/prims_f_r272_dbg1 && echo built
cd $Q; rm -rf runs/DBG1 decks/DBG1.*
export G27=$Q/guard OMP_NUM_THREADS=1 RUNS272=$Q/runs BIN272=$RES/bin/prims_f_r272_dbg1
t0=95.7263; WALL=900 bash $Q/slot27b.sh LIGHT 100 bash $Q/rerun272.sh $Q/runs/X_T4C06_C110S DBG1 "time_dim=96.4"
grep -h "DBG" $Q/runs/DBG1.stdout $Q/logs/DBG1.log 2>/dev/null | sort | uniq -c | sort -rn | head -8 | cut -c1-250
grep -E "^status|reached" $Q/runs/DBG1/run_status.txt | tr '\n' ' '
