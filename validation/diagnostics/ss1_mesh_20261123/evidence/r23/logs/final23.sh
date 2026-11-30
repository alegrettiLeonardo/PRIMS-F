#!/bin/bash
# round 23: final regression of the committed sources (binary $FINALBIN): unit tests, defaults and options of rounds 13-18
# bitwise, R18 baseline, native restart (Euler and BDF2), first 20 s of the round-21 DOE points A and C, the round-22
# remap/BDF2 ledger (P0.3) and the round-22 ROBUST run XF_BDF2_130 bitwise (new options default off)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r23; W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
FB=${FINALBIN:?FINALBIN}; O=$Q/final_r23; mkdir -p $O; export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
cp $W/tmp/unit_tests/summary.json $O/unit_tests_summary.json 2>/dev/null
python3 -c "import json;s=json.load(open('$O/unit_tests_summary.json'));print('unit tests', s['status'], sum(1 for t in s['tests'] if t['status']=='PASS'), 'of', len(s['tests']))" > $O/summary.txt
echo "binary $FB sha256 $(sha256sum $RES/bin/$FB | cut -c1-64); HEAD $(git -C $W rev-parse --short HEAD); dirty: $(git -C $W status --short scr Makefile | wc -l) files" >> $O/summary.txt
FINALBIN=$FB NJ=${NJ:-3} bash $Q/regr23.sh
cat $O/options.txt >> $O/summary.txt
BIN=$RES/bin/$FB $D/baselines/check_r18_baseline.sh $O/baseline 2>&1 | tail -1 >> $O/summary.txt
BIN=$RES/bin/$FB $D/baselines/check_restart.sh $O/restart 2>&1 | tail -4 >> $O/summary.txt
BIN=$RES/bin/$FB $D/baselines/check_restart_bdf2.sh $O/restart_bdf2 dt_max_s=0.0625 2>&1 | tail -6 >> $O/summary.txt
BIN=$RES/bin/$FB $D/baselines/check_remap_ledger_bdf2.sh $O/remap_ledger 2>&1 | tail -2 >> $O/summary.txt
c=$(ls -d $O/remap_ledger/runs/RLX_* | grep -v '\.' | tail -1)
cmp -s <(awk -F, 'NR>1' $RES/r22/runs/XF_BDF2_130/monitor.csv) <(awk -F, 'NR>1' $c/monitor.csv) && cmp -s $RES/r22/runs/XF_BDF2_130/checkpoint.dat $c/checkpoint.dat \
  && echo "R22 ROBUST XF_BDF2_130 (BDF2, two exits): final == r22f (monitor, checkpoint bitwise)" >> $O/summary.txt || echo "R22 ROBUST XF_BDF2_130: final DIFFERS from r22f" >> $O/summary.txt
export BIN22=$RES/bin/$FB WINDOW_S=3600 MIN_ADVANCE_S=1e-6
for c in A C; do RUNS=$Q/runs DECKS=$Q/decks $RES/r22/rerun21.sh DOE_${c}_N51 ID23_${c}20 time_dim=20.0
  r=$Q/runs/ID23_${c}20; [ -d $r ] || r=$RES/r22/runs/ID23_${c}20
  ok=1; for f in front.csv riser_front.csv; do a=$(awk -F, 'NR>1&&$2+0<=19.9' $RES/r21/runs/DOE_${c}_N51/$f | sha256sum); b=$(awk -F, 'NR>1&&$2+0<=19.9' $r/$f | sha256sum); [ "$a" = "$b" ] || ok=0; done
  a=$(awk -F, 'NR>1&&$1+0<=19.9' $RES/r21/runs/DOE_${c}_N51/monitor.csv | sha256sum); b=$(awk -F, 'NR>1&&$1+0<=19.9' $r/monitor.csv | sha256sum); [ "$a" = "$b" ] || ok=0
  [ $ok = 1 ] && echo "DOE point $c, first 19.9 s: final == round-21 run (r21e), monitor/front/riser_front rows bitwise" >> $O/summary.txt || echo "DOE point $c, first 19.9 s: final DIFFERS from the round-21 run" >> $O/summary.txt
done
date > $O/DONE
