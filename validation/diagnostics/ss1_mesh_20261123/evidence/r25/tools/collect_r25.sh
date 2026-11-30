#!/bin/bash
# Round 25: copy light evidence into the repository (raw data stay in RES/r25). No deletion anywhere.
set -u; exec < /dev/null
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r25
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25
E=$W/validation/diagnostics/ss1_mesh_20261123/evidence/r25
A=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r25-20261127
mkdir -p $E/runs $E/manifests $E/analysis $E/fig $E/regression $E/logs/jobs $E/operations/incidents $E/tools $E/montgomery
for d in $Q/runs/*/; do n=$(basename $d); m=$E/runs/$n; mkdir -p $m
  for f in run_status.txt GUARD_STATUS.json last_rejected_iteration.txt closure_contract.txt inlet_contract.txt MANIFEST.json; do
    [ -f $d/$f ] && cp $d/$f $m/; done
  [ -f $Q/runs/$n.stdout ] && tr -d '\0' < $Q/runs/$n.stdout | tail -40 > $m/stdout_tail.txt
  if [ -f $d/monitor.csv ]; then
    case $n in E[3-7]*_*|S6_*) gzip -9 -c $d/monitor.csv > $m/monitor.csv.gz
        [ -f $d/cranfield.csv ] && gzip -9 -c $d/cranfield.csv > $m/cranfield.csv.gz
        case $n in E7*) [ -f $d/equipment.csv ] && gzip -9 -c $d/equipment.csv > $m/equipment.csv.gz ;; esac ;;
      *) te=$(tail -1 $d/monitor.csv | cut -d, -f1); awk -F, -v t=$te 'NR==1||$1+0>=t-100' $d/monitor.csv | gzip -9 > $m/monitor_last100s.csv.gz ;; esac
  fi
done
cp $Q/decks/*.nml $Q/decks/*.manifest.json $E/manifests/ 2>/dev/null
cp $Q/analysis/*.json $Q/analysis/*.txt $E/analysis/ 2>/dev/null
for s in jac_audit p14 cf_fix; do [ -d $Q/analysis/$s ] && { mkdir -p $E/analysis/$s; find $Q/analysis/$s -maxdepth 1 -type f \( -name '*.log' -o -name '*.txt' -o -name '*.csv' \) -size -3M -exec cp {} $E/analysis/$s/ \; ; }; done
mkdir -p $E/analysis/rs_cycle; cp $Q/analysis/rs_cycle/summary.txt $E/analysis/rs_cycle/ 2>/dev/null
cp $Q/analysis/fig25/*.png $Q/analysis/fig25/*.gif $E/fig/ 2>/dev/null
cp $Q/final_r25/summary.txt $Q/final_r25/options.txt $Q/final_r25/pytest.log $Q/final_r25/unit_tests_pre.log $Q/final_r25/unit_tests_pre.summary $E/regression/ 2>/dev/null
cp $W/tmp/unit_tests/summary.json $E/regression/unit_tests_summary.json 2>/dev/null
cp $Q/guard/samples.tsv $E/operations/guard_samples.tsv 2>/dev/null; cp $Q/guard_test/samples.tsv $E/operations/guard_test_samples.tsv 2>/dev/null
cp $Q/guard_test/STOP_* $E/operations/ 2>/dev/null; cp $Q/incidents/*.txt $E/operations/incidents/ 2>/dev/null
cp $Q/analysis/p14/p14_test5.log $E/operations/ 2>/dev/null
cp $A/logs/*.log $E/operations/ 2>/dev/null; cp $A/backup/SHA256SUMS $E/operations/backup_SHA256SUMS 2>/dev/null
cp $A/backup/UNPROTECTED_RAW_summary.txt $A/backup/toolchain.txt $E/operations/ 2>/dev/null
cp $Q/jobs/*.sh $E/logs/jobs/ 2>/dev/null; cp $Q/logs/doe25*.out $Q/logs/final25.out $E/logs/ 2>/dev/null
cp $Q/job.sh $Q/rerun.sh $Q/resume.sh $Q/guard25.sh $Q/slot25.sh $E/logs/ 2>/dev/null
cp $S/*.py $S/*.sh $S/notes.md $E/tools/ 2>/dev/null
cp $S/bg_recovery.json $E/analysis/ 2>/dev/null
{ echo "# Montgomery (2002) PDF sha256 d5a5db2f701e28437cd67a4571d8f5b338b8f3d358dc350d082bbbb3105aaaf0, 270 pages"
  echo "# printed page = PDF index - 18 (checked on p. 31, 47-74, 163, 185-193, 226-228, 250-252); no text reproduced"
  echo "pdf_index,printed_page"; for i in $(seq 19 270); do echo "$i,$((i-18))"; done; } > $E/montgomery/pdf_page_map.csv
(cd $E && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)
du -sh $E; find $E -type f | wc -l
