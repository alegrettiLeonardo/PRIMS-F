#!/bin/bash
# R24 final regression of the committed sources (binary $FINALBIN), every run through slotc.sh (global limit of 4):
# unit tests (summary of run_unit_tests.py), default path and options of rounds 13-18 bitwise (R23 checks), R18
# baseline, native restart Euler/BDF2, remap ledger, R22 XF_BDF2_130, DOE A/C of R21, and the R23 options (FLUX
# fixture, tabulated boundaries, BDF2 RESTART) bitwise against the R23 runs over a common window.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; Q3=$RES/r23; Q13=$RES/r13; Q14=$RES/r14
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
FB=${FINALBIN:?FINALBIN}; O=$Q/final_r24; mkdir -p $O; export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
S=$Q/jobs/slotc.sh
(cd $W && nice python3 scripts/run_unit_tests.py --timeout 1500 > $O/unit_tests.log 2>&1)
python3 -c "import json;s=json.load(open('$W/tmp/unit_tests/summary.json'));print('unit tests', s['status'], sum(1 for t in s['tests'] if t['status']=='PASS'), 'of', len(s['tests']))" > $O/summary.txt
echo "binary $FB sha256 $(sha256sum $RES/bin/$FB | cut -c1-64); HEAD $(git -C $W rev-parse --short HEAD); dirty: $(git -C $W status --short scr Makefile | wc -l) files" >> $O/summary.txt
export BIN=$RES/bin/$FB RUNS=$Q/runs DECKS=$Q/decks WINDOW_S=600 MIN_ADVANCE_S=1e-2 NOTE="round 24 final regression"
A=$RES/runs/R0_N51_dt0.125_T20
run() { id=$1; shift; bash $S $D/run_preflight.sh $id 3600 time_dim=20.0 "$@" > $Q/logs/$id.log 2>&1; }
run R4w_DEFAULT
for opt in "ASM:newton_jacobian='ASSEMBLED'" "CS:chexal_derivative='COMPLEX_STEP'" "PW:junction_t1_acoustic_curve='PIECEWISE'" "DELTA:u1_storage='DELTA'" "IJU2:junction_seal_ijac_u2='PRESSURE'" \
           "MEMO:closure_geometry_cache='MEMO'" "NEWTONG:closure_geometry_cache='NEWTON'" "SPLIT:roe_path_quadrature='SPLIT'" "BDF2:time_scheme='BDF2'"; do
  run R4w_${opt%%:*} "${opt#*:}"; done
run R4w_PICARD "dissipation_mode='PICARD'" "newton_jacobian='ASSEMBLED'" newton_max=120
run R4w_COUPLED "dissipation_mode='FULLY_IMPLICIT'" "newton_jacobian='COUPLED'" "roe_path_quadrature='SPLIT'"
BASE=$Q13/decks/BEN_N51_dt0.125.nml bash $S $D/run_preflight.sh R4w_BEN_T30 3600 time_dim=30.0 > $Q/logs/R4w_BEN_T30.log 2>&1
T=$(grep -o 'time_dim=[0-9.]*' $RES/r16/decks/FX16_BEN_DYN3.nml | tail -1)
BASE=$RES/r16/decks/FX16_BEN_DYN3.nml bash $S $D/run_preflight.sh R4w_DYN3 1800 $T > $Q/logs/R4w_DYN3.log 2>&1
BASE=$Q13/decks/BEN_N51_dt0.125.nml bash $S $D/run_preflight.sh R4w_SUB17 3600 time_dim=100.0 "junction_front='SUBCELL'" > $Q/logs/R4w_SUB17.log 2>&1
BASE=$Q13/decks/BEN_N51_dt0.125.nml bash $S $D/run_preflight.sh R4w_LIM18 7200 time_dim=500.0 "junction_front='SUBCELL'" "gas_flux_positivity='LIMITED'" "newton_gas_update='EXPONENTIAL'" "boundary_jacobian_u2='FORWARD'" "junction_seal_ijac_u2='PRESSURE'" > $Q/logs/R4w_LIM18.log 2>&1
B=$Q/runs/R4w_DEFAULT; X=$O/options.txt; : > $X
for x in monitor.csv conservation.csv fields.csv boundary_conditions.csv junction_transmission.csv momentum_ledger.csv checkpoint.dat rejected_proposals.csv; do
  cmp -s $A/$x $B/$x && echo "DEFAULT IDENTICAL $x" >> $X || echo "DEFAULT DIFF $x" >> $X; done
diff <(grep -v -E 'seconds|cpu|wall' $A/run_status.txt) <(grep -v -E 'seconds|cpu|wall' $B/run_status.txt) > /dev/null && echo "DEFAULT IDENTICAL run_status.txt (except timings)" >> $X || echo "DEFAULT DIFF run_status.txt" >> $X
for tag in ASM CS PW DELTA IJU2 MEMO NEWTONG SPLIT BDF2; do ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv; do cmp -s $Q13/runs/R0o_N51_T20_$tag/$x $Q/runs/R4w_$tag/$x || ok=0; done
  [ $ok = 1 ] && echo "$tag: final == round-13 option run (monitor, checkpoint, junction bitwise)" >> $X || echo "$tag: final DIFFERS from round 13" >> $X; done
cmp -s $Q13/runs/R0o_N51_T20_PICARD/monitor.csv $Q/runs/R4w_PICARD/monitor.csv && echo "PICARD: final == round 13 (monitor bitwise)" >> $X || echo "PICARD: DIFFERS" >> $X
cmp -s $Q13/runs/R0o_N51_T20_COUPLED/monitor.csv $Q/runs/R4w_COUPLED/monitor.csv && echo "COUPLED+SPLIT: final == round 13 (monitor bitwise)" >> $X || echo "COUPLED+SPLIT: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv; do cmp -s $Q14/runs/R0q_BEN_T30_MEMO/$x $Q/runs/R4w_BEN_T30/$x || ok=0; done; [ $ok = 1 ] && echo "BENDIKSEN fixed: final == R0q_BEN_T30_MEMO (bitwise)" >> $X || echo "BENDIKSEN: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv regime.csv; do cmp -s $RES/r16/runs/FX16_BEN_DYN3/$x $Q/runs/R4w_DYN3/$x || ok=0; done; [ $ok = 1 ] && echo "DYNAMIC_BURR: final == FX16_BEN_DYN3 (bitwise)" >> $X || echo "DYNAMIC_BURR: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv front.csv; do cmp -s $RES/r17/runs/S17H_BEN_SUB_N51/$x $Q/runs/R4w_SUB17/$x || ok=0; done; [ $ok = 1 ] && echo "SUBCELL r17: final == S17H_BEN_SUB_N51 (bitwise)" >> $X || echo "SUBCELL r17: DIFFERS" >> $X
ok=1; for x in monitor.csv checkpoint.dat junction_transmission.csv front.csv gas_flux_limiter.csv; do cmp -s $RES/r18/runs/P18D_LIM/$x $Q/runs/R4w_LIM18/$x || ok=0; done; [ $ok = 1 ] && echo "LIMITED r18: final == P18D_LIM (bitwise)" >> $X || echo "LIMITED r18: DIFFERS" >> $X
cat $X >> $O/summary.txt
bash $S $D/baselines/check_r18_baseline.sh $O/baseline 2>&1 | tail -1 >> $O/summary.txt
bash $S $D/baselines/check_restart.sh $O/restart 2>&1 | tail -4 >> $O/summary.txt
bash $S $D/baselines/check_restart_bdf2.sh $O/restart_bdf2 dt_max_s=0.0625 2>&1 | tail -6 >> $O/summary.txt
bash $S $D/baselines/check_remap_ledger_bdf2.sh $O/remap_ledger 2>&1 | tail -2 >> $O/summary.txt
c=$(ls -d $O/remap_ledger/runs/RLX_* | grep -v '\.' | tail -1)
cmp -s <(awk -F, 'NR>1' $RES/r22/runs/XF_BDF2_130/monitor.csv) <(awk -F, 'NR>1' $c/monitor.csv) && cmp -s $RES/r22/runs/XF_BDF2_130/checkpoint.dat $c/checkpoint.dat \
  && echo "R22 ROBUST XF_BDF2_130 (BDF2, two exits): final == r22f (monitor, checkpoint bitwise)" >> $O/summary.txt || echo "R22 ROBUST XF_BDF2_130: final DIFFERS from r22f" >> $O/summary.txt
export BIN22=$RES/bin/$FB WINDOW_S=3600 MIN_ADVANCE_S=1e-6
for c in A C; do RUNS=$Q/runs DECKS=$Q/decks bash $S $RES/r22/rerun21.sh DOE_${c}_N51 ID24_${c}20 time_dim=20.0
  r=$Q/runs/ID24_${c}20; [ -d $r ] || r=$RES/r22/runs/ID24_${c}20
  ok=1; for f in front.csv riser_front.csv; do a=$(awk -F, 'NR>1&&$2+0<=19.9' $RES/r21/runs/DOE_${c}_N51/$f | sha256sum); b=$(awk -F, 'NR>1&&$2+0<=19.9' $r/$f | sha256sum); [ "$a" = "$b" ] || ok=0; done
  a=$(awk -F, 'NR>1&&$1+0<=19.9' $RES/r21/runs/DOE_${c}_N51/monitor.csv | sha256sum); b=$(awk -F, 'NR>1&&$1+0<=19.9' $r/monitor.csv | sha256sum); [ "$a" = "$b" ] || ok=0
  [ $ok = 1 ] && echo "DOE point $c, first 19.9 s: final == round-21 run (r21e), monitor/front/riser_front rows bitwise" >> $O/summary.txt || echo "DOE point $c, first 19.9 s: final DIFFERS" >> $O/summary.txt
done
# R23 options with the R24 binary: the same run prefix bitwise against the R23 runs
export BIN24=$RES/bin/$FB
cmpwin() { # cmpwin R23RUN R24RUN tmax
  ok=1; for f in monitor.csv fields.csv conservation.csv; do a=$(awk -F, -v m=$3 'NR>1&&$1+0<=m' $Q3/runs/$1/$f | sha256sum); b=$(awk -F, -v m=$3 'NR>1&&$1+0<=m' $Q/runs/$2/$f | sha256sum); [ "$a" = "$b" ] || ok=0; done
  [ $ok = 1 ] && echo "R23 $1 (t <= $3 s): R24 final == R23 run (monitor, fields, conservation rows bitwise)" >> $O/summary.txt || echo "R23 $1: R24 final DIFFERS" >> $O/summary.txt; }
bash $S bash $Q/rerun.sh $Q3/runs/P11V_FEE_SGR R4x_FLUX time_dim=30.0; cmpwin P11V_FEE_SGR R4x_FLUX 29.9
bash $S bash $Q/rerun.sh $Q3/runs/DOE_C4_GAS_PS R4x_TAB time_dim=444.0; cmpwin DOE_C4_GAS_PS R4x_TAB 443.9
bash $S bash $Q/rerun.sh $Q3/runs/T2_F_dt0.0625 R4x_BDF2RST time_dim=60.0; cmpwin T2_F_dt0.0625 R4x_BDF2RST 59.9
date > $O/DONE
