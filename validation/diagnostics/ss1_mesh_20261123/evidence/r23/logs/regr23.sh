#!/bin/bash
# round 23: default path and option regressions of rounds 13-18 with the final binary (same checks as regr22f.sh)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r23; Q13=$RES/r13; Q14=$RES/r14
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
mkdir -p $Q/final_r23
O=$Q/final_r23/options.txt; : > $O
export BIN=$RES/bin/${FINALBIN:-prims_f_r23_final} RUNS=$Q/runs DECKS=$Q/decks WINDOW_S=600 MIN_ADVANCE_S=1e-2 NOTE="round 23 final regression"
NJ=${NJ:-3}; slot() { while [ $(jobs -rp | wc -l) -ge $NJ ]; do wait -n; done; }
A=$RES/runs/R0_N51_dt0.125_T20
run() { id=$1; shift; $D/run_preflight.sh $id 3600 time_dim=20.0 "$@" > $Q/logs/$id.log 2>&1; }
slot; run R0w_DEFAULT &
for opt in "ASM:newton_jacobian='ASSEMBLED'" "CS:chexal_derivative='COMPLEX_STEP'" "PW:junction_t1_acoustic_curve='PIECEWISE'" "DELTA:u1_storage='DELTA'" "IJU2:junction_seal_ijac_u2='PRESSURE'" \
           "MEMO:closure_geometry_cache='MEMO'" "NEWTONG:closure_geometry_cache='NEWTON'" "SPLIT:roe_path_quadrature='SPLIT'" "BDF2:time_scheme='BDF2'"; do
  tag=${opt%%:*}; kv=${opt#*:}; slot; run R0w_$tag "$kv" &
done
slot; run R0w_PICARD "dissipation_mode='PICARD'" "newton_jacobian='ASSEMBLED'" newton_max=120 &
slot; run R0w_COUPLED "dissipation_mode='FULLY_IMPLICIT'" "newton_jacobian='COUPLED'" "roe_path_quadrature='SPLIT'" &
slot; ( BASE=$Q13/decks/BEN_N51_dt0.125.nml $D/run_preflight.sh R0w_BEN_T30 3600 time_dim=30.0 > $Q/logs/R0w_BEN_T30.log 2>&1 ) &
T=$(grep -o 'time_dim=[0-9.]*' $RES/r16/decks/FX16_BEN_DYN3.nml | tail -1)
slot; ( BASE=$RES/r16/decks/FX16_BEN_DYN3.nml $D/run_preflight.sh R0w_DYN3 1800 $T > $Q/logs/R0w_DYN3.log 2>&1 ) &
slot; ( BASE=$Q13/decks/BEN_N51_dt0.125.nml $D/run_preflight.sh R0w_SUB17 3600 time_dim=100.0 "junction_front='SUBCELL'" > $Q/logs/R0w_SUB17.log 2>&1 ) &
slot; ( BASE=$Q13/decks/BEN_N51_dt0.125.nml $D/run_preflight.sh R0w_LIM18 7200 time_dim=500.0 "junction_front='SUBCELL'" "gas_flux_positivity='LIMITED'" "newton_gas_update='EXPONENTIAL'" "boundary_jacobian_u2='FORWARD'" "junction_seal_ijac_u2='PRESSURE'" > $Q/logs/R0w_LIM18.log 2>&1 ) &
wait
B=$Q/runs/R0w_DEFAULT
for x in monitor.csv conservation.csv fields.csv boundary_conditions.csv junction_transmission.csv momentum_ledger.csv checkpoint.dat rejected_proposals.csv; do
  cmp -s $A/$x $B/$x && echo "DEFAULT IDENTICAL $x" >> $O || echo "DEFAULT DIFF $x" >> $O; done
diff <(grep -v -E 'seconds|cpu|wall' $A/run_status.txt) <(grep -v -E 'seconds|cpu|wall' $B/run_status.txt) > /dev/null && echo "DEFAULT IDENTICAL run_status.txt (except timings)" >> $O || echo "DEFAULT DIFF run_status.txt" >> $O
for tag in ASM CS PW DELTA IJU2 MEMO NEWTONG SPLIT BDF2; do ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv; do cmp -s $Q13/runs/R0o_N51_T20_$tag/$x $Q/runs/R0w_$tag/$x || ok=0; done
  [ $ok = 1 ] && echo "$tag: final == round-13 option run (monitor, checkpoint, junction bitwise)" >> $O || echo "$tag: final DIFFERS from round 13" >> $O; done
cmp -s $Q13/runs/R0o_N51_T20_PICARD/monitor.csv $Q/runs/R0w_PICARD/monitor.csv && echo "PICARD: final == round 13 (monitor bitwise)" >> $O || echo "PICARD: DIFFERS" >> $O
cmp -s $Q13/runs/R0o_N51_T20_COUPLED/monitor.csv $Q/runs/R0w_COUPLED/monitor.csv && echo "COUPLED+SPLIT: final == round 13 (monitor bitwise)" >> $O || echo "COUPLED+SPLIT: DIFFERS" >> $O
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv; do cmp -s $Q14/runs/R0q_BEN_T30_MEMO/$x $Q/runs/R0w_BEN_T30/$x || ok=0; done; [ $ok = 1 ] && echo "BENDIKSEN fixed: final == R0q_BEN_T30_MEMO (bitwise)" >> $O || echo "BENDIKSEN: DIFFERS" >> $O
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv regime.csv; do cmp -s $RES/r16/runs/FX16_BEN_DYN3/$x $Q/runs/R0w_DYN3/$x || ok=0; done; [ $ok = 1 ] && echo "DYNAMIC_BURR: final == FX16_BEN_DYN3 (bitwise)" >> $O || echo "DYNAMIC_BURR: DIFFERS" >> $O
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv front.csv; do cmp -s $RES/r17/runs/S17H_BEN_SUB_N51/$x $Q/runs/R0w_SUB17/$x || ok=0; done; [ $ok = 1 ] && echo "SUBCELL r17: final == S17H_BEN_SUB_N51 (bitwise)" >> $O || echo "SUBCELL r17: DIFFERS" >> $O
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv front.csv gas_flux_limiter.csv; do cmp -s $RES/r18/runs/P18D_LIM/$x $Q/runs/R0w_LIM18/$x || ok=0; done; [ $ok = 1 ] && echo "LIMITED r18: final == P18D_LIM (bitwise)" >> $O || echo "LIMITED r18: DIFFERS" >> $O
touch $Q/regr23.DONE
