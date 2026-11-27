#!/bin/bash
# R25 final regression of the committed sources. Binary rebuilt from HEAD and compared with the campaign binary; every
# run through slot25.sh LIGHT. Default path and R13-R18 options bitwise (R13/R14/R16/R17/R18 runs), R18 baseline, native
# restart Euler/BDF2, remap ledger, R22 XF_BDF2_130, R21 DOE A/C, R23 options and R24 options (DYNAMIC separator, VALVE
# feed, GAS bound) bitwise against the original runs over a common window; pytest 123 + 22.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; Q3=$RES/r23; Q4=$RES/r24; Q13=$RES/r13; Q14=$RES/r14
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
O=$Q/final_r25; mkdir -p $O; export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
printf '#!/bin/bash\nexec bash %s/slot25.sh LIGHT "$@"\n' $Q > $Q/jobs/slotl.sh; S=$Q/jobs/slotl.sh
# final binary from HEAD (clean tree) == campaign binary r25b ?
(cd $W && [ -z "$(git status --short scr Makefile)" ] && make -s > $O/build.log 2>&1 && cp bin/prims_f $RES/bin/prims_f_r25_final)
FB=prims_f_r25_final
{ echo "HEAD $(git -C $W rev-parse --short HEAD); dirty: $(git -C $W status --short scr Makefile | wc -l) files"
  echo "prims_f_r25_final $(sha256sum $RES/bin/prims_f_r25_final | cut -c1-64)"; echo "prims_f_r25b      $(sha256sum $RES/bin/prims_f_r25b | cut -c1-64)"
  cmp -s $RES/bin/prims_f_r25_final $RES/bin/prims_f_r25b && echo "final binary IDENTICAL to the campaign binary r25b" || echo "final binary DIFFERS from r25b"
  grep -h 'unit tests' $O/unit_tests_pre.summary 2>/dev/null; } > $O/summary.txt
export BIN=$RES/bin/$FB RUNS=$Q/runs DECKS=$Q/decks WINDOW_S=600 MIN_ADVANCE_S=1e-2 NOTE="round 25 final regression"
A=$RES/runs/R0_N51_dt0.125_T20
run() { id=$1; shift; bash $S $D/run_preflight.sh $id 3600 time_dim=20.0 "$@" > $Q/logs/$id.log 2>&1; }
run R5w_DEFAULT
for opt in "ASM:newton_jacobian='ASSEMBLED'" "CS:chexal_derivative='COMPLEX_STEP'" "PW:junction_t1_acoustic_curve='PIECEWISE'" "DELTA:u1_storage='DELTA'" "IJU2:junction_seal_ijac_u2='PRESSURE'" \
           "MEMO:closure_geometry_cache='MEMO'" "NEWTONG:closure_geometry_cache='NEWTON'" "SPLIT:roe_path_quadrature='SPLIT'" "BDF2:time_scheme='BDF2'"; do
  run R5w_${opt%%:*} "${opt#*:}"; done
run R5w_PICARD "dissipation_mode='PICARD'" "newton_jacobian='ASSEMBLED'" newton_max=120
run R5w_COUPLED "dissipation_mode='FULLY_IMPLICIT'" "newton_jacobian='COUPLED'" "roe_path_quadrature='SPLIT'"
BASE=$Q13/decks/BEN_N51_dt0.125.nml bash $S $D/run_preflight.sh R5w_BEN_T30 3600 time_dim=30.0 > $Q/logs/R5w_BEN_T30.log 2>&1
T=$(grep -o 'time_dim=[0-9.]*' $RES/r16/decks/FX16_BEN_DYN3.nml | tail -1)
BASE=$RES/r16/decks/FX16_BEN_DYN3.nml bash $S $D/run_preflight.sh R5w_DYN3 1800 $T > $Q/logs/R5w_DYN3.log 2>&1
BASE=$Q13/decks/BEN_N51_dt0.125.nml bash $S $D/run_preflight.sh R5w_SUB17 3600 time_dim=100.0 "junction_front='SUBCELL'" > $Q/logs/R5w_SUB17.log 2>&1
BASE=$Q13/decks/BEN_N51_dt0.125.nml bash $S $D/run_preflight.sh R5w_LIM18 7200 time_dim=500.0 "junction_front='SUBCELL'" "gas_flux_positivity='LIMITED'" "newton_gas_update='EXPONENTIAL'" "boundary_jacobian_u2='FORWARD'" "junction_seal_ijac_u2='PRESSURE'" > $Q/logs/R5w_LIM18.log 2>&1
B=$Q/runs/R5w_DEFAULT; X=$O/options.txt; : > $X
for x in monitor.csv conservation.csv fields.csv boundary_conditions.csv junction_transmission.csv momentum_ledger.csv checkpoint.dat rejected_proposals.csv; do
  cmp -s $A/$x $B/$x && echo "DEFAULT IDENTICAL $x" >> $X || echo "DEFAULT DIFF $x" >> $X; done
diff <(grep -v -E 'seconds|cpu|wall' $A/run_status.txt) <(grep -v -E 'seconds|cpu|wall' $B/run_status.txt) > /dev/null && echo "DEFAULT IDENTICAL run_status.txt (except timings)" >> $X || echo "DEFAULT DIFF run_status.txt" >> $X
for tag in ASM CS PW DELTA IJU2 MEMO NEWTONG SPLIT BDF2; do ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv; do cmp -s $Q13/runs/R0o_N51_T20_$tag/$x $Q/runs/R5w_$tag/$x || ok=0; done
  [ $ok = 1 ] && echo "$tag: final == round-13 option run (monitor, checkpoint, junction bitwise)" >> $X || echo "$tag: final DIFFERS from round 13" >> $X; done
cmp -s $Q13/runs/R0o_N51_T20_PICARD/monitor.csv $Q/runs/R5w_PICARD/monitor.csv && echo "PICARD: final == round 13 (monitor bitwise)" >> $X || echo "PICARD: DIFFERS" >> $X
cmp -s $Q13/runs/R0o_N51_T20_COUPLED/monitor.csv $Q/runs/R5w_COUPLED/monitor.csv && echo "COUPLED+SPLIT: final == round 13 (monitor bitwise)" >> $X || echo "COUPLED+SPLIT: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv; do cmp -s $Q14/runs/R0q_BEN_T30_MEMO/$x $Q/runs/R5w_BEN_T30/$x || ok=0; done; [ $ok = 1 ] && echo "BENDIKSEN fixed: final == R0q_BEN_T30_MEMO (bitwise)" >> $X || echo "BENDIKSEN: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv regime.csv; do cmp -s $RES/r16/runs/FX16_BEN_DYN3/$x $Q/runs/R5w_DYN3/$x || ok=0; done; [ $ok = 1 ] && echo "DYNAMIC_BURR: final == FX16_BEN_DYN3 (bitwise)" >> $X || echo "DYNAMIC_BURR: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv front.csv; do cmp -s $RES/r17/runs/S17H_BEN_SUB_N51/$x $Q/runs/R5w_SUB17/$x || ok=0; done; [ $ok = 1 ] && echo "SUBCELL r17: final == S17H_BEN_SUB_N51 (bitwise)" >> $X || echo "SUBCELL r17: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv front.csv gas_flux_limiter.csv; do cmp -s $RES/r18/runs/P18D_LIM/$x $Q/runs/R5w_LIM18/$x || ok=0; done; [ $ok = 1 ] && echo "LIMITED r18: final == P18D_LIM (bitwise)" >> $X || echo "LIMITED r18: DIFFERS" >> $X
cat $X >> $O/summary.txt
bash $S $D/baselines/check_r18_baseline.sh $O/baseline 2>&1 | tail -1 >> $O/summary.txt
bash $S $D/baselines/check_restart.sh $O/restart 2>&1 | tail -4 >> $O/summary.txt
bash $S $D/baselines/check_restart_bdf2.sh $O/restart_bdf2 dt_max_s=0.0625 2>&1 | tail -6 >> $O/summary.txt
bash $S $D/baselines/check_remap_ledger_bdf2.sh $O/remap_ledger 2>&1 | tail -2 >> $O/summary.txt
c=$(ls -d $O/remap_ledger/runs/RLX_* | grep -v '\.' | tail -1)
cmp -s <(awk -F, 'NR>1' $RES/r22/runs/XF_BDF2_130/monitor.csv) <(awk -F, 'NR>1' $c/monitor.csv) && cmp -s $RES/r22/runs/XF_BDF2_130/checkpoint.dat $c/checkpoint.dat \
  && echo "R22 ROBUST XF_BDF2_130 (BDF2, two exits): final == r22f (monitor, checkpoint bitwise)" >> $O/summary.txt || echo "R22 ROBUST XF_BDF2_130: final DIFFERS from r22f" >> $O/summary.txt
export BIN22=$RES/bin/$FB WINDOW_S=3600 MIN_ADVANCE_S=1e-6
for c in A C; do RUNS=$Q/runs DECKS=$Q/decks bash $S $RES/r22/rerun21.sh DOE_${c}_N51 ID25_${c}20 time_dim=20.0
  r=$Q/runs/ID25_${c}20; [ -d $r ] || r=$RES/r22/runs/ID25_${c}20
  ok=1; for f in front.csv riser_front.csv; do a=$(awk -F, 'NR>1&&$2+0<=19.9' $RES/r21/runs/DOE_${c}_N51/$f | sha256sum); b=$(awk -F, 'NR>1&&$2+0<=19.9' $r/$f | sha256sum); [ "$a" = "$b" ] || ok=0; done
  a=$(awk -F, 'NR>1&&$1+0<=19.9' $RES/r21/runs/DOE_${c}_N51/monitor.csv | sha256sum); b=$(awk -F, 'NR>1&&$1+0<=19.9' $r/monitor.csv | sha256sum); [ "$a" = "$b" ] || ok=0
  [ $ok = 1 ] && echo "DOE point $c, first 19.9 s: final == round-21 run (r21e), monitor/front/riser_front rows bitwise" >> $O/summary.txt || echo "DOE point $c, first 19.9 s: final DIFFERS" >> $O/summary.txt
done
export BIN25=$RES/bin/$FB
cmpwin() { # cmpwin ROUND_RUNS_DIR ORIG R25RUN tmax files...
  d=$1; o=$2; n=$3; m=$4; shift 4; ok=1; for f in "$@"; do a=$(awk -F, -v m=$m 'NR>1&&$1+0<=m' $d/$o/$f | sha256sum); b=$(awk -F, -v m=$m 'NR>1&&$1+0<=m' $Q/runs/$n/$f | sha256sum); [ "$a" = "$b" ] || ok=0; done
  [ $ok = 1 ] && echo "$o (t <= $m s): R25 final == original run ($*, rows bitwise)" >> $O/summary.txt || echo "$o: R25 final DIFFERS" >> $O/summary.txt; }
bash $S bash $Q/rerun.sh $Q3/runs/P11V_FEE_SGR R5x_FLUX time_dim=30.0; cmpwin $Q3/runs P11V_FEE_SGR R5x_FLUX 29.9 monitor.csv fields.csv conservation.csv
bash $S bash $Q/rerun.sh $Q3/runs/DOE_C4_GAS_PS R5x_TAB time_dim=444.0; cmpwin $Q3/runs DOE_C4_GAS_PS R5x_TAB 443.9 monitor.csv fields.csv conservation.csv
bash $S bash $Q/rerun.sh $Q3/runs/T2_F_dt0.0625 R5x_BDF2RST time_dim=60.0; cmpwin $Q3/runs T2_F_dt0.0625 R5x_BDF2RST 59.9 monitor.csv fields.csv conservation.csv
# R24 options: DYNAMIC separator (D2), VALVE feed (D3), both (D4) from 414 s and the GAS bound fixture from t = 0
bash $S bash $Q/rerun.sh $Q4/runs/D2_SEP R5y_D2 time_dim=444.0; cmpwin $Q4/runs D2_SEP R5y_D2 443.9 monitor.csv conservation.csv
bash $S bash $Q/rerun.sh $Q4/runs/D4_BOTH R5y_D4 time_dim=444.0; cmpwin $Q4/runs D4_BOTH R5y_D4 443.9 monitor.csv conservation.csv
bash $S bash $Q/rerun.sh $Q4/analysis/p11/runs/P11W_FLUX_GAS R5y_GAS time_dim=30.0; cmpwin $Q4/analysis/p11/runs P11W_FLUX_GAS R5y_GAS 29.9 monitor.csv conservation.csv
for p in D2_SEP:R5y_D2 D4_BOTH:R5y_D4; do o=${p%%:*}; n=${p#*:}
  a=$(awk -F, 'NR>1&&$2+0<=443.9' $Q4/runs/$o/equipment.csv | cut -d, -f1-16 | sha256sum); b=$(awk -F, 'NR>1&&$2+0<=443.9' $Q/runs/$n/equipment.csv | cut -d, -f1-16 | sha256sum)
  [ "$a" = "$b" ] && echo "$o equipment.csv state columns 1-16 (t <= 443.9 s): R25 final == R24 (bitwise)" >> $O/summary.txt || echo "$o equipment.csv state columns: R25 final DIFFERS from R24" >> $O/summary.txt; done
# pytest
(cd $W && PYTHONPATH=scripts timeout 1800 python3 -m pytest -q -p no:cacheprovider tests/ > $O/pytest.log 2>&1; echo "tests rc=$?" >> $O/pytest.log
 PRIMS_BIN=$RES/bin/$FB PRIMS_BASE=$W/validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/T95_dt0.125_j2/T95_dt0.125_j2.nml \
   timeout 1800 python3 -m pytest -q -p no:cacheprovider -rs $D/test_preflight.py $D/test_make_deck.py >> $O/pytest.log 2>&1; echo "diag rc=$?" >> $O/pytest.log)
grep -E 'passed|failed|rc=' $O/pytest.log | tr '\n' ' ' | sed 's/^/pytest: /' >> $O/summary.txt; echo >> $O/summary.txt
date > $O/DONE
cat $O/summary.txt
