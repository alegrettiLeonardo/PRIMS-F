#!/bin/bash
# R26 P2.1: third diagnostic copy -- which return of DFduj gives status 1 (inputs, alpha, densities) and which call of
# t1s_curvez (initial flux at U_M or RK4 stage, with z) fails; rerun the P11V restart fixture (66.5668 s, WAVE).
set -u; exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; T=$Q/build_diag1625c
rm -rf $T; mkdir -p $T; git -C $W archive HEAD scr Makefile | tar -x -C $T
j=$T/scr/module_jacobian.f90; f=$T/scr/module_simulate_pipe_riser.f90
python3 - $j $f <<'EOF'
import sys
j, f = sys.argv[1], sys.argv[2]
s = open(j).read()
s = s.replace("    if (.not. all(ieee_is_finite([alpha,rhol,rhog,ul,ug,Cl,Cg,w_u,w_rho,w_P]))) return\n",
 "    if (.not. all(ieee_is_finite([alpha,rhol,rhog,ul,ug,Cl,Cg,w_u,w_rho,w_P]))) then\n      write(0,'(a,5es14.6)')'DIAGJ1 nonfinite input a,rl,rg,ul,ug=',alpha,rhol,rhog,ul,ug; return\n    end if\n")
s = s.replace("    if (alpha<=0.0_wp .or. alpha>=1.0_wp .or. min(rhol,rhog,Cl,Cg,w_u,w_rho,w_P)<=0.0_wp) return\n",
 "    if (alpha<=0.0_wp .or. alpha>=1.0_wp .or. min(rhol,rhog,Cl,Cg,w_u,w_rho,w_P)<=0.0_wp) then\n      write(0,'(a,5es14.6)')'DIAGJ2 domain a,rl,rg,ul,ug=',alpha,rhol,rhog,ul,ug; return\n    end if\n")
s = s.replace("    if (.not. all(ieee_is_finite([fa,frg,frl,fug,ful]))) return\n",
 "    if (.not. all(ieee_is_finite([fa,frg,frl,fug,ful]))) then\n      write(0,'(a,6es14.6)')'DIAGJ3 closure derivative nonfinite a,fa,frg,frl,fug,ful=',alpha,fa,frg,frl,fug,ful; return\n    end if\n")
open(j, 'w').write(s)
t = open(f).read()
t = t.replace("      call t1_flux(u0,th,cid,f,v,code);if(code/=0)return\n      ! Fixed-steps mode",
 "      call t1_flux(u0,th,cid,f,v,code);if(code/=0)then;write(0,'(a,i0,3es14.6)')'DIAGZ initial flux at U_M code,u0=',code,u0;return;endif\n      ! Fixed-steps mode")
t = t.replace("        call t1s_fieldz(w,z,th,cid,k1,code,wellc);if(code/=0)return\n",
 "        call t1s_fieldz(w,z,th,cid,k1,code,wellc);if(code/=0)then;write(0,'(a,2i4,3es14.6)')'DIAGZ k1 step,code,z,w=',i,code,z,w;return;endif\n")
open(f, 'w').write(t)
EOF
grep -c 'DIAGJ' $j; grep -c 'DIAGZ' $f
cd $T && make -s 2>&1 | grep -i -E ' error' | head; cp $T/bin/prims_f $RES/bin/prims_f_r26_diag1625c
R3=$RES/r23/runs
BIN26=$RES/bin/prims_f_r26_diag1625c bash $Q/priority26.sh 5 bash $Q/rerun26.sh $R3/P11V_FEE_SGR D1625C_WAVE time_dim=67.0 "restart_file='$R3/P11V_FEE_SGR/restart.dat'" "initial_u_file=''"
grep -a -E '^(termination_reason|reached_time_s)' $Q/runs/D1625C_WAVE/run_status.txt
tr -d '\0' < $Q/runs/D1625C_WAVE.stdout | grep -a -E 'DIAGJ|DIAGZ' | sort | uniq -c | sort -rn | head -8
echo "-- last"; tr -d '\0' < $Q/runs/D1625C_WAVE.stdout | grep -a -E 'DIAGJ|DIAGZ' | tail -4
