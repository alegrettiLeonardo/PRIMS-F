#!/bin/bash
# R25 P0.4 (second attempt): underflow halting enabled only from the start of the time loop (diagnostic copy of the
# sources in RES/r25/uflow_src; the worktree is untouched). U2_WAVE / U2_GAS as in p04_uflow.sh.
exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R3=$RES/r23/runs
D=$Q/uflow_src
if [ ! -e $RES/bin/prims_f_r25b_uflow2 ]; then
  mkdir -p $D; cp $W/Makefile $D/; cp -r $W/scr $D/
  grep -q 'equip_on=sep_dyn_on.or.feed_dyn_on;eq_restored=.false.' $D/scr/module_simulate_pipe_riser.f90 || { echo "anchor not found"; exit 3; }
  sed -i 's/^\(    \)equip_on=sep_dyn_on.or.feed_dyn_on;eq_restored=.false./\1block\n\1  use,intrinsic::ieee_exceptions,only:ieee_set_halting_mode,ieee_underflow\n\1  call ieee_set_halting_mode(ieee_underflow,.true.)\n\1end block\n&/' $D/scr/module_simulate_pipe_riser.f90
  grep -n -B1 -A4 'ieee_set_halting_mode(ieee_underflow' $D/scr/module_simulate_pipe_riser.f90 | head -8
  cd $D && make all DIR_OBJ=tmp/uf2 EXE=bin/prims_f_uf2 \
    FFLAGS='-std=f2018 -O1 -g -fimplicit-none -ffree-line-length-none -fopenmp $(CALLBACK_FLAGS) -Wa,--noexecstack -Jtmp/uf2 -Itmp/uf2 -Iscr -fbacktrace' \
    LDFLAGS='$(LDFLAGS_CHECKALL)' > $Q/logs/uflow2_build.log 2>&1 || { tail -20 $Q/logs/uflow2_build.log; exit 2; }
  cp $D/bin/prims_f_uf2 $RES/bin/prims_f_r25b_uflow2
fi
export BIN25=$RES/bin/prims_f_r25b_uflow2
bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $R3/P11V_FEE_SGR U2_WAVE time_dim=70.0 &
sleep 20
bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $R3/P11V_FEE_SGR U2_GAS time_dim=70.0 "gas_flux_bound_speed='GAS'" &
wait
for r in U2_WAVE U2_GAS; do echo "== $r"; grep -E 'termination|reached_time' $Q/runs/$r/run_status.txt 2>/dev/null
  tr -d '\0' < $Q/runs/$r.stdout | grep -a -A16 'Backtrace' | grep -a -E 'at |#' | head -14
  tr -d '\0' < $Q/runs/$r.stdout | grep -a 't(s)=' | tail -1; done
