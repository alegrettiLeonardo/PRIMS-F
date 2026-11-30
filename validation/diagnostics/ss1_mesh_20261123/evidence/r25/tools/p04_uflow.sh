#!/bin/bash
# R25 P0.4: where does the first floating-point UNDERFLOW happen on the way to the 3625 failure?
# Debug variant built in tmp/uflow (production objects untouched); trap on underflow with backtrace.
#  U_WAVE: P11V_FEE_SGR of R23 (FLUX residual, bound speed WAVE) from t = 0, expected 3625/9625 at 66.57 s
#  U_GAS : same + gas_flux_bound_speed='GAS'
exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R3=$RES/r23/runs
cd $W
if [ ! -e $RES/bin/prims_f_r25b_uflow ]; then
  make all DIR_OBJ=tmp/uflow EXE=bin/prims_f_uflow \
    FFLAGS='-std=f2018 -O1 -g -fimplicit-none -ffree-line-length-none -fopenmp $(CALLBACK_FLAGS) -Wa,--noexecstack -Jtmp/uflow -Itmp/uflow -Iscr -fbacktrace -ffpe-trap=underflow' \
    LDFLAGS='$(LDFLAGS_CHECKALL)' > $Q/logs/uflow_build.log 2>&1 || { tail -20 $Q/logs/uflow_build.log; exit 2; }
  cp bin/prims_f_uflow $RES/bin/prims_f_r25b_uflow
fi
sha256sum $RES/bin/prims_f_r25b_uflow
export BIN25=$RES/bin/prims_f_r25b_uflow
bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $R3/P11V_FEE_SGR U_WAVE time_dim=70.0 &
sleep 20
bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $R3/P11V_FEE_SGR U_GAS time_dim=70.0 "gas_flux_bound_speed='GAS'" &
wait
for r in U_WAVE U_GAS; do echo "== $r"; grep -E 'termination|reached_time' $Q/runs/$r/run_status.txt 2>/dev/null
  tr -d '\0' < $Q/runs/$r.stdout | grep -a -A14 -i 'floating\|underflow\|backtrace' | head -30
  tr -d '\0' < $Q/runs/$r.stdout | grep -a 't(s)=' | tail -1; done
