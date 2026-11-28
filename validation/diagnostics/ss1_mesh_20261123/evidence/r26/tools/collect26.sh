#!/bin/bash
# Round 26: copy light evidence into the repository (raw data stay in RES/r26). No deletion anywhere.
set -u; exec < /dev/null
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis
D=$W/validation/diagnostics/ss1_mesh_20261123; E=$D/evidence/r26
B=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r26-20261128
mkdir -p $E/runs $E/manifests $E/analysis $E/figures $E/linmap $E/p1 $E/regression $E/logs/jobs $E/operations/incidents $E/tools $E/criteria
# per-run: status, manifests, guard, contracts, stdout tail; monitor of the map/case runs (gz) or its last 100 s
for d in $Q/runs/*/; do n=$(basename $d); m=$E/runs/$n; mkdir -p $m
  for f in run_status.txt GUARD_STATUS.json last_rejected_iteration.txt closure_contract.txt inlet_contract.txt MANIFEST.json COMPACTION.tsv STITCH.txt; do
    [ -f $d/$f ] && cp $d/$f $m/; done
  [ -f $Q/runs/$n.stdout ] && tr -d '\0' < $Q/runs/$n.stdout | tail -40 > $m/stdout_tail.txt
  if [ -f $d/monitor.csv ]; then
    case $n in M26*|P16N_*|P3T_*|G26*|qBL_*) gzip -9 -c $d/monitor.csv > $m/monitor.csv.gz ;;
      *) te=$(tail -1 $d/monitor.csv | cut -d, -f1); awk -F, -v t=$te 'NR==1||$1+0>=t-100' $d/monitor.csv | gzip -9 > $m/monitor_last100s.csv.gz ;; esac
  fi
done
cp $Q/decks/*.nml $Q/decks/*.manifest.json $E/manifests/ 2>/dev/null
# analysis products (JSON/TXT, frozen criteria, classifier, stitched-run records)
cp $A/*.json $A/*.txt $A/*.py $E/analysis/ 2>/dev/null
cp $A/criteria/* $E/criteria/
mkdir -p $E/analysis/stitched; for s in $A/stitched/*/; do [ -f $s/STITCH.txt ] && cp $s/STITCH.txt $E/analysis/stitched/$(basename $s).STITCH.txt; done
cp $A/pointstate/*.txt $E/analysis/ 2>/dev/null
# linear map: spectra summaries (no binaries), progress
cp $Q/linmap/*.spec.json $Q/linmap/*.spec.txt $Q/linmap/points*.txt $Q/linmap/progress.txt $E/linmap/ 2>/dev/null
# P1 constitutive products and figures
cp -r $Q/p1/maps $Q/p1/*.json $E/p1/ 2>/dev/null; cp $Q/p1/fig/*.png $E/figures/ 2>/dev/null
cp $Q/p0/R25_CATENARY_BASELINE.json $D/baselines/R25_CATENARY_BASELINE.json
# figures and animations
cp $A/map_pilot.png $A/fig/*.png $E/figures/ 2>/dev/null; cp $A/anim/*.gif $A/anim/*.png $A/anim/events.* $E/figures/ 2>/dev/null
cp $Q/quad/*.csv $E/analysis/ 2>/dev/null
# regression
cp $Q/final_r26/summary.txt $Q/final_r26/options.txt $Q/final_r26/pytest.log $Q/final_r26/unit_tests.log $E/regression/ 2>/dev/null
cp $W/tmp/unit_tests/summary.json $E/regression/unit_tests_summary.json 2>/dev/null
mkdir -p $E/regression/pre_commit; cp $Q/regression/*.log $Q/regression/*.txt $E/regression/pre_commit/ 2>/dev/null
# operations: guard samples, incidents, backup manifest, launch scripts
cp $Q/guard/samples.tsv $E/operations/guard_samples.tsv 2>/dev/null; cp $Q/gk/*.tsv $E/operations/ 2>/dev/null
cp $Q/incidents/* $E/operations/incidents/ 2>/dev/null
cp $B/backup/SHA256SUMS $E/operations/backup_SHA256SUMS 2>/dev/null; cp $B/logs/*.log $E/operations/ 2>/dev/null
cp $Q/jobs/*.sh $Q/jobs/*.job $Q/jobs/*.args $E/logs/jobs/ 2>/dev/null; cp $Q/logs/finished.log $Q/logs/autolin.log $E/logs/ 2>/dev/null
cp $Q/*.sh $E/logs/ 2>/dev/null
for f in $S/*.py $S/*.sh; do case $(basename $f) in getprompt.py) continue;; esac; cp $f $E/tools/; done
(cd $E && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)
du -sh $E; find $E -type f | wc -l; ls $E
