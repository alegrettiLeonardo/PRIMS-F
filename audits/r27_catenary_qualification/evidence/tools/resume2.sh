#!/bin/bash
# finalisation phase: guard27b (MAXCAP 2, commit margin 6 GB, external reserve 8 GB); resume the two most informative
# interrupted family-A/B runs and run the case-2 SS1 regression anchor; LIM18 windowed comparison (no solver)
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
python3 $S/guard27b_patch.py $Q/guard27.sh $Q/guard27b.sh; chmod +x $Q/guard27b.sh
# slot27b checks a live '[g]uard27.sh' process: guard27b.sh matches 'guard27' only partially -> run it under the name guard27.sh in its own dir
mkdir -p $Q/g2; cp $Q/guard27b.sh $Q/g2/guard27.sh
echo "$(date -Is) finalisation: guard27b MAXCAP=2 COMMIT_MARGIN_MB=6144 EXT_RESERVE=8192" >> $Q/incidents/EMERGENCY_20261130T0838.txt
mv $Q/guard/STOP_PREVENTIVE $Q/incidents/STOP_PREVENTIVE_20261130T1131.txt
MAXCAP=2 COMMIT_MARGIN_MB=6144 EXT_RESERVE=8192 setsid nohup bash $Q/g2/guard27.sh $Q/guard > $Q/guard/guard_final.log 2>&1 < /dev/null &
sleep 10; pgrep -af '[g]uard27.sh' | head -2; tail -1 $Q/guard/samples.tsv | cut -f1,2,5,6,12,13,14
export BIN27=$RES/bin/prims_f_r27e
for id in R27_T3C03 R27_T3C12; do
  [ -d $Q/runs/${id}_R ] && mv $Q/runs/${id}_R $Q/runs/killed_${id}_R_$(date +%H%M)
  rm -f $Q/decks/${id}_R.*
  bash $Q/launch27b.sh MEDIUM 400 resume $Q/runs/$id ${id}_R
done
bash $Q/launch27b.sh MEDIUM 400 rerun $RES/r26/runs/M26_T3C02 R27_T3C02 "junction_seal_flux_scale='ACOUSTIC'" \
  "bendiksen_transition='LINEAR'" "recovery_root_test='BRACKET'" "domain_monitor='WARN'"
# LIM18 regression over the window the guard let it run
cat_() { [ -f $1 ] && cat $1 || zcat $1.gz; }
m=$(tail -1 $Q/fruns/R7w_LIM18/monitor.csv | cut -d, -f1 | awk '{print $1-0.2}'); ok=1
for f in monitor.csv front.csv gas_flux_limiter.csv; do k=$(cat_ $RES/r18/runs/P18D_LIM/$f | head -1 | tr ',' '\n' | grep -n -x 'time_s' | cut -d: -f1); [ -z "$k" ] && k=1
  a=$(cat_ $RES/r18/runs/P18D_LIM/$f | awk -F, -v m=$m -v k=$k 'NR>1&&$k+0<=m' | sha256sum); b=$(cat_ $Q/fruns/R7w_LIM18/$f | awk -F, -v m=$m -v k=$k 'NR>1&&$k+0<=m' | sha256sum); [ "$a" = "$b" ] || ok=0; done
[ $ok = 1 ] && echo "LIMITED r18 (t <= $m s, run stopped by the guard at 11:31): final == P18D_LIM (monitor, front, limiter rows bitwise)" | tee -a $Q/final_r27/summary.txt || echo "LIMITED r18 (t <= $m s): DIFFERS" | tee -a $Q/final_r27/summary.txt
