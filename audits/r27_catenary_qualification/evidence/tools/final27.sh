#!/bin/bash
# R27 final regression of the committed sources (one SEQ token, runs sequential). Binary rebuilt from HEAD (clean tree).
# Default path and R13-R18 options bitwise against the original runs; R18 baseline; native restart Euler/BDF2; remap
# ledger; R22 XF_BDF2_130; R21 DOE A/C; R23-R25 options; R26 LINEAR identity; R27: default identity vs R26 final, D6 BDF2
# with ACOUSTIC (release and debug complete), domain monitor STOP; unit tests (debug, -fcheck=all); pytest.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; Q3=$RES/r23; Q4=$RES/r24; Q5=$RES/r25; Q13=$RES/r13; Q14=$RES/r14
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
O=$Q/final_r27; mkdir -p $O $Q/fruns $Q/fdecks; export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
FB=prims_f_r27_final
{
echo "HEAD $(git -C $W rev-parse --short HEAD); dirty scr/Makefile: $(git -C $W status --short scr Makefile | wc -l) files"
T=$Q/build_final; rm -rf $T; mkdir -p $T; (cd $W && git archive HEAD scr Makefile | tar -x -C $T)
(cd $T && make -s > build.log 2>&1) && cp $T/bin/prims_f $RES/bin/$FB
(cd $T && make -s check_all > build_check.log 2>&1) && cp $T/bin/prims_f_check_all $RES/bin/prims_f_r27_final_check_all
echo "prims_f_r27_final $(sha256sum $RES/bin/$FB | cut -c1-64)"
echo "prims_f_r27e (campaign) $(sha256sum $RES/bin/prims_f_r27e | cut -c1-64)  differs only by the bdf_reason initialisation (BDF2 restart_step0.dat)"
} > $O/summary.txt
(cd $W && nice -n 5 python3 scripts/run_unit_tests.py --timeout 1500 > $O/unit_tests.log 2>&1)
python3 -c "import json;s=json.load(open('$W/tmp/unit_tests/summary.json'));print('unit tests', s['status'], sum(1 for t in s['tests'] if t['status']=='PASS'), 'of', len(s['tests']), '(debug build, -fcheck=all, HEAD sources)');[print(' ',t['name'],t['status']) for t in s['tests'] if t['status']!='PASS']" >> $O/summary.txt
# ---- default path and R13-R18 options
export BIN=$RES/bin/$FB RUNS=$Q/fruns DECKS=$Q/fdecks WINDOW_S=600 MIN_ADVANCE_S=1e-2 NOTE="round 27 final regression"
A=$RES/runs/R0_N51_dt0.125_T20
run() { id=$1; shift; [ -d $Q/fruns/$id ] || bash $D/run_preflight.sh $id 3600 time_dim=20.0 "$@" > $Q/logs/$id.log 2>&1; }
run R7w_DEFAULT
for opt in "ASM:newton_jacobian='ASSEMBLED'" "CS:chexal_derivative='COMPLEX_STEP'" "PW:junction_t1_acoustic_curve='PIECEWISE'" "DELTA:u1_storage='DELTA'" "IJU2:junction_seal_ijac_u2='PRESSURE'" \
           "MEMO:closure_geometry_cache='MEMO'" "NEWTONG:closure_geometry_cache='NEWTON'" "SPLIT:roe_path_quadrature='SPLIT'" "BDF2:time_scheme='BDF2'"; do
  run R7w_${opt%%:*} "${opt#*:}"; done
run R7w_PICARD "dissipation_mode='PICARD'" "newton_jacobian='ASSEMBLED'" newton_max=120
run R7w_COUPLED "dissipation_mode='FULLY_IMPLICIT'" "newton_jacobian='COUPLED'" "roe_path_quadrature='SPLIT'"
[ -d $Q/fruns/R7w_BEN_T30 ] || BASE=$Q13/decks/BEN_N51_dt0.125.nml bash $D/run_preflight.sh R7w_BEN_T30 3600 time_dim=30.0 > $Q/logs/R7w_BEN_T30.log 2>&1
TT=$(grep -o 'time_dim=[0-9.]*' $RES/r16/decks/FX16_BEN_DYN3.nml | tail -1)
[ -d $Q/fruns/R7w_DYN3 ] || BASE=$RES/r16/decks/FX16_BEN_DYN3.nml bash $D/run_preflight.sh R7w_DYN3 1800 $TT > $Q/logs/R7w_DYN3.log 2>&1
[ -d $Q/fruns/R7w_SUB17 ] || BASE=$Q13/decks/BEN_N51_dt0.125.nml bash $D/run_preflight.sh R7w_SUB17 3600 time_dim=100.0 "junction_front='SUBCELL'" > $Q/logs/R7w_SUB17.log 2>&1
[ -d $Q/fruns/R7w_LIM18 ] || BASE=$Q13/decks/BEN_N51_dt0.125.nml bash $D/run_preflight.sh R7w_LIM18 7200 time_dim=500.0 "junction_front='SUBCELL'" "gas_flux_positivity='LIMITED'" "newton_gas_update='EXPONENTIAL'" "boundary_jacobian_u2='FORWARD'" "junction_seal_ijac_u2='PRESSURE'" > $Q/logs/R7w_LIM18.log 2>&1
cat_() { [ -f $1 ] && cat $1 || zcat $1.gz; }
B=$Q/fruns/R7w_DEFAULT; X=$O/options.txt; : > $X
for x in monitor.csv conservation.csv fields.csv boundary_conditions.csv junction_transmission.csv momentum_ledger.csv checkpoint.dat rejected_proposals.csv; do
  cmp -s $A/$x <(cat_ $B/$x) && echo "DEFAULT IDENTICAL $x" >> $X || echo "DEFAULT DIFF $x" >> $X; done
diff <(grep -v -E 'seconds|cpu|wall' $A/run_status.txt) <(grep -v -E 'seconds|cpu|wall' $B/run_status.txt) > /dev/null && echo "DEFAULT IDENTICAL run_status.txt (except timings)" >> $X || echo "DEFAULT DIFF run_status.txt" >> $X
for tag in ASM CS PW DELTA IJU2 MEMO NEWTONG SPLIT BDF2; do ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv; do cmp -s $Q13/runs/R0o_N51_T20_$tag/$x <(cat_ $Q/fruns/R7w_$tag/$x) || ok=0; done
  [ $ok = 1 ] && echo "$tag: final == round-13 option run (monitor, checkpoint, junction bitwise)" >> $X || echo "$tag: final DIFFERS from round 13" >> $X; done
cmp -s $Q13/runs/R0o_N51_T20_PICARD/monitor.csv <(cat_ $Q/fruns/R7w_PICARD/monitor.csv) && echo "PICARD: final == round 13 (monitor bitwise)" >> $X || echo "PICARD: DIFFERS" >> $X
cmp -s $Q13/runs/R0o_N51_T20_COUPLED/monitor.csv <(cat_ $Q/fruns/R7w_COUPLED/monitor.csv) && echo "COUPLED+SPLIT: final == round 13 (monitor bitwise)" >> $X || echo "COUPLED+SPLIT: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv; do cmp -s $Q14/runs/R0q_BEN_T30_MEMO/$x <(cat_ $Q/fruns/R7w_BEN_T30/$x) || ok=0; done; [ $ok = 1 ] && echo "BENDIKSEN fixed: final == R0q_BEN_T30_MEMO (bitwise)" >> $X || echo "BENDIKSEN: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv regime.csv; do cmp -s $RES/r16/runs/FX16_BEN_DYN3/$x <(cat_ $Q/fruns/R7w_DYN3/$x) || ok=0; done; [ $ok = 1 ] && echo "DYNAMIC_BURR: final == FX16_BEN_DYN3 (bitwise)" >> $X || echo "DYNAMIC_BURR: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv front.csv; do cmp -s $RES/r17/runs/S17H_BEN_SUB_N51/$x <(cat_ $Q/fruns/R7w_SUB17/$x) || ok=0; done; [ $ok = 1 ] && echo "SUBCELL r17: final == S17H_BEN_SUB_N51 (bitwise)" >> $X || echo "SUBCELL r17: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv front.csv gas_flux_limiter.csv; do cmp -s $RES/r18/runs/P18D_LIM/$x <(cat_ $Q/fruns/R7w_LIM18/$x) || ok=0; done; [ $ok = 1 ] && echo "LIMITED r18: final == P18D_LIM (bitwise)" >> $X || echo "LIMITED r18: DIFFERS" >> $X
cat $X >> $O/summary.txt
# ---- baselines, restart, ledger
export RUNS=$Q/fruns DECKS=$Q/fdecks
bash $D/baselines/check_r18_baseline.sh $O/baseline 2>&1 | tail -1 >> $O/summary.txt
bash $D/baselines/check_restart.sh $O/restart 2>&1 | tail -4 >> $O/summary.txt
bash $D/baselines/check_restart_bdf2.sh $O/restart_bdf2 dt_max_s=0.0625 2>&1 | tail -6 >> $O/summary.txt
bash $D/baselines/check_remap_ledger_bdf2.sh $O/remap_ledger 2>&1 | tail -2 >> $O/summary.txt
c=$(ls -d $O/remap_ledger/runs/RLX_* 2>/dev/null | grep -v '\.' | tail -1)
[ -n "$c" ] && cmp -s <(awk -F, 'NR>1' $RES/r22/runs/XF_BDF2_130/monitor.csv) <(awk -F, 'NR>1' $c/monitor.csv) && cmp -s $RES/r22/runs/XF_BDF2_130/checkpoint.dat $c/checkpoint.dat \
  && echo "R22 ROBUST XF_BDF2_130 (BDF2, two exits): final == r22f (monitor, checkpoint bitwise)" >> $O/summary.txt || echo "R22 ROBUST XF_BDF2_130: final DIFFERS from r22f" >> $O/summary.txt
export BIN22=$RES/bin/$FB WINDOW_S=3600 MIN_ADVANCE_S=1e-6
for c in A C; do [ -d $Q/fruns/ID27_${c}20 ] || RUNS=$Q/fruns DECKS=$Q/fdecks bash $RES/r22/rerun21.sh DOE_${c}_N51 ID27_${c}20 time_dim=20.0 > /dev/null 2>&1
  r=$Q/fruns/ID27_${c}20; [ -d $r ] || r=$RES/r22/runs/ID27_${c}20
  ok=1; for f in front.csv riser_front.csv; do a=$(awk -F, 'NR>1&&$2+0<=19.9' $RES/r21/runs/DOE_${c}_N51/$f | sha256sum); b=$(cat_ $r/$f | awk -F, 'NR>1&&$2+0<=19.9' | sha256sum); [ "$a" = "$b" ] || ok=0; done
  a=$(awk -F, 'NR>1&&$1+0<=19.9' $RES/r21/runs/DOE_${c}_N51/monitor.csv | sha256sum); b=$(cat_ $r/monitor.csv | awk -F, 'NR>1&&$1+0<=19.9' | sha256sum); [ "$a" = "$b" ] || ok=0
  [ $ok = 1 ] && echo "DOE point $c, first 19.9 s: final == round-21 run (r21e), monitor/front/riser_front rows bitwise" >> $O/summary.txt || echo "DOE point $c, first 19.9 s: final DIFFERS" >> $O/summary.txt
done
# ---- R23/R24/R25/R26 options against the original runs over a common window
export BIN27=$RES/bin/$FB
cmpwin() { o=$1; n=$2; m=$3; shift 3; ok=1; for f in "$@"; do k=$(cat_ $o/$f | head -1 | tr -d '\r' | tr ',' '\n' | grep -n -x 'time_s' | cut -d: -f1); [ -z "$k" ] && k=1
    a=$(cat_ $o/$f | awk -F, -v m=$m -v k=$k 'NR>1&&$k+0<=m' | sha256sum); b=$(cat_ $Q/runs/$n/$f | awk -F, -v m=$m -v k=$k 'NR>1&&$k+0<=m' | sha256sum); [ "$a" = "$b" ] || ok=0; done
  [ $ok = 1 ] && echo "$(basename $o) (t <= $m s): R27 final == original run ($*, rows bitwise)" >> $O/summary.txt || echo "$(basename $o): R27 final DIFFERS ($*)" >> $O/summary.txt; }
rr() { [ -d $Q/runs/$2 ] || bash $Q/rerun27.sh "$@"; }
rr $Q3/runs/P11V_FEE_SGR R7x_FLUX time_dim=30.0; cmpwin $Q3/runs/P11V_FEE_SGR R7x_FLUX 29.9 monitor.csv fields.csv conservation.csv
rr $Q3/runs/DOE_C4_GAS_PS R7x_TAB time_dim=444.0; cmpwin $Q3/runs/DOE_C4_GAS_PS R7x_TAB 443.9 monitor.csv fields.csv conservation.csv
rr $Q3/runs/T2_F_dt0.0625 R7x_BDF2RST time_dim=60.0; cmpwin $Q3/runs/T2_F_dt0.0625 R7x_BDF2RST 59.9 monitor.csv fields.csv conservation.csv
rr $Q4/runs/D2_SEP R7y_D2 time_dim=444.0; cmpwin $Q4/runs/D2_SEP R7y_D2 443.9 monitor.csv conservation.csv
rr $Q4/runs/D4_BOTH R7y_D4 time_dim=444.0; cmpwin $Q4/runs/D4_BOTH R7y_D4 443.9 monitor.csv conservation.csv
rr $Q4/analysis/p11/runs/P11W_FLUX_GAS R7y_GAS time_dim=30.0; cmpwin $Q4/analysis/p11/runs/P11W_FLUX_GAS R7y_GAS 29.9 monitor.csv conservation.csv
rr $Q5/runs/E6_LCPC R7z_CRAN time_dim=444.0; cmpwin $Q5/runs/E6_LCPC R7z_CRAN 443.9 monitor.csv conservation.csv cranfield.csv
rr $Q3/runs/BCREF_E_N51 R7q_STEP time_dim=60.0; rr $Q3/runs/BCREF_E_N51 R7q_LIN time_dim=60.0 "bendiksen_transition='LINEAR'"
ok=1; for f in monitor.csv fields.csv conservation.csv junction_transmission.csv momentum_ledger.csv; do cmp -s <(cat_ $Q/runs/R7q_STEP/$f) <(cat_ $Q/runs/R7q_LIN/$f) || ok=0; done
cmp -s $Q/runs/R7q_STEP/restart.dat $Q/runs/R7q_LIN/restart.dat || ok=0
[ $ok = 1 ] && echo "R26 LINEAR on the SS1 reference (60 s): identical to STEP (monitor, fields, conservation, junction, ledger, restart)" >> $O/summary.txt || echo "R26 LINEAR on the SS1 reference: DIFFERS from STEP" >> $O/summary.txt
cmpwin $Q3/runs/BCREF_E_N51 R7q_STEP 59.9 monitor.csv conservation.csv
# ---- R27: BRACKET on the SS1 reference (no corner recovery expected: identical); monitor OFF/WARN identity
rr $Q3/runs/BCREF_E_N51 R7q_BRK time_dim=60.0 "recovery_root_test='BRACKET'" "bendiksen_transition='LINEAR'"
ok=1; for f in monitor.csv fields.csv conservation.csv junction_transmission.csv; do cmp -s <(cat_ $Q/runs/R7q_STEP/$f) <(cat_ $Q/runs/R7q_BRK/$f) || ok=0; done
[ $ok = 1 ] && echo "R27 BRACKET (+LINEAR) on the SS1 reference (60 s): identical to STEP default" >> $O/summary.txt || echo "R27 BRACKET (+LINEAR) on the SS1 reference: DIFFERS from STEP" >> $O/summary.txt
rr $Q3/runs/BCREF_E_N51 R7q_WARN time_dim=60.0 "domain_monitor='WARN'"
ok=1; for f in monitor.csv fields.csv conservation.csv junction_transmission.csv; do cmp -s <(cat_ $Q/runs/R7q_STEP/$f) <(cat_ $Q/runs/R7q_WARN/$f) || ok=0; done
[ $ok = 1 ] && echo "R27 domain_monitor WARN on the SS1 reference (60 s): solution identical to OFF; events: $(($(wc -l < $Q/runs/R7q_WARN/domain_events.csv)-1))" >> $O/summary.txt || echo "R27 domain_monitor WARN changes the solution" >> $O/summary.txt
# ---- R27: domain monitor STOP on the family-A fixture (T3C05, LINEAR+BRACKET, transition at 34.76 s)
rr $RES/r26/runs/M26L_T3C05 R7m_STOP "restart_file='$Q/decks/FA_T3C05.restart_source.dat'" "initial_u_file=''" time_dim=36.0 \
  "recovery_root_test='BRACKET'" "junction_seal_flux_scale='ACOUSTIC'" "domain_monitor='STOP'"
echo "R27 domain_monitor STOP (T3C05 fixture): $(grep -E '^status=|reached_time_s|termination_reason' $Q/runs/R7m_STOP/run_status.txt | tr '\n' ' ' | tr -s ' '); first event: $(sed -n 2p $Q/runs/R7m_STOP/domain_events.csv | cut -d, -f1-9)" >> $O/summary.txt
# ---- R27: D6 BDF2 with ACOUSTIC (the debug/release divergence of the P0 contract was the family-B face test)
for b in $FB prims_f_r27_final_check_all; do
  id=R7d_${b#prims_f_}; [ -d $Q/fruns/$id ] || BIN=$RES/bin/$b BASE=$D/baselines/fixtures/BEN_N51_dt0.125.nml bash $D/baselines/run_r20_baseline.sh $id 14400 time_dim=30.0 \
    "initial_u_file='$D/baselines/fixtures/U_BEN_N51_dp250.txt'" "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'" "junction_seal_flux_scale='ACOUSTIC'" > $Q/logs/$id.log 2>&1
  echo "R27 D6 BDF2+ACOUSTIC $b: $(grep -E '^status=|reached_time_s|termination_reason' $Q/fruns/$id/run_status.txt | tr '\n' ' ' | tr -s ' ')" >> $O/summary.txt
done
# ---- pytest
(cd $W && PYTHONPATH=scripts timeout 1800 python3 -m pytest -q -p no:cacheprovider tests/ > $O/pytest.log 2>&1; echo "tests rc=$?" >> $O/pytest.log
 cd $D && PRIMS_BIN=$RES/bin/$FB PRIMS_BASE=$W/validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/T95_dt0.125_j2/T95_dt0.125_j2.nml PYTHONPATH=$W/scripts:$D \
   timeout 1800 python3 -m pytest -q -p no:cacheprovider -rs $D/test_preflight.py $D/test_make_deck.py >> $O/pytest.log 2>&1; echo "diag rc=$?" >> $O/pytest.log)
grep -E 'passed|failed|skipped|rc=' $O/pytest.log | tr '\n' ' ' | sed 's/^/pytest: /' >> $O/summary.txt; echo >> $O/summary.txt
date > $O/DONE
cat $O/summary.txt
