#!/bin/bash
# R27 evidence -> audits/r27_catenary_qualification/evidence (versioned; large text dumps gzipped; raw runs stay in RES)
set -u
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; W=~/Documentos/PRIMS-F-ss1-mesh-20261123
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
A=$W/audits/r27_catenary_qualification; E=$A/evidence; rm -rf $E; mkdir -p $E/{p0,p1,p2,p3,p4,campaign,regression,operations,tools,fixtures}
# P0 restart contract
for d in p0_restart_final p0_restart_final2; do [ -f $Q/$d/driver.log ] && cp $Q/$d/driver.log $E/p0/$d.driver.log; done
cp $Q/p0_restart_final2/P0.diff $E/p0/ 2>/dev/null
cp $Q/runs/RSTD_A/restart_layout.txt $E/p0/restart_layout_N51.txt 2>/dev/null
# P1 family B: dumps (first of each case, gzip) + analyzer summary + fixture runs status
for f in $Q/p1/t1fail_*_1.txt; do gzip -c $f > $E/p1/$(basename $f).gz; done
python3 $S/t1dump_an.py $Q/p1/t1fail_T3C04_1.txt > $E/p1/t1fail_T3C04_1.summary.txt 2>/dev/null
for c in T3C03 T3C04 T4C02 T4C04 T4C09 T4C06; do for sc in FLUX ACOUSTIC; do d=$Q/runs/FB1_${c}_$sc; [ -f $d/run_status.txt ] && { echo "== FB1_${c}_$sc"; grep -E '^status=|reached_time_s|termination_reason' $d/run_status.txt; }; done; done > $E/p1/fixtures_family_B.txt
for c in T3C04 T4C02 T4C09 T3C03 T4C04 T4C06; do [ -f $Q/decks/FB_$c.restart_source.dat ] && cp $Q/decks/FB_$c.restart_source.dat $E/fixtures/; done
# P2 family A: recovery dumps (gzip), fixture runs, hyperbolicity
for f in $Q/p2/recfail_*.txt; do gzip -c $f > $E/p2/$(basename $f).gz; done
python3 $S/recdump_an.py $Q/p2/recfail_*.txt > $E/p2/recfail_summary.txt 2>/dev/null
for c in T3C11 T3C05 T3C06 T4C01 T3C08 T3C12 T4C05; do for m in RESIDUAL BRACKET; do d=$Q/runs/FA2_${c}_$m; [ -f $d/run_status.txt ] && { echo "== FA2_${c}_$m"; grep -E '^status=|reached_time_s|termination_reason|domain_event_starts' $d/run_status.txt; cat $d/domain_events.csv 2>/dev/null | head -12; }; done; done > $E/p2/fixtures_family_A.txt
for c in T3C11 T3C05 T3C06 T4C01 T3C08 T3C12 T4C05; do [ -f $Q/decks/FA_$c.restart_source.dat ] && cp $Q/decks/FA_$c.restart_source.dat $E/fixtures/; done
cp $Q/p2h/hyperbolicity_alpha_c.json $E/p2/ 2>/dev/null
# P3 profiling
cp $Q/p3prof/*.txt $Q/p3prof/*.time $E/p3/ 2>/dev/null
# P4 domain monitor tests
grep -v '^ *[0-9]* |' $Q/logs/dommon.bg.log > $E/p4/domain_monitor_tests.txt 2>/dev/null
for d in DM_T3C02_WARN; do cp $Q/runs/$d/domain_events.csv $E/p4/$d.domain_events.csv 2>/dev/null; done
cp $Q/runs/R7m_STOP/domain_events.csv $E/p4/R7m_STOP.domain_events.csv 2>/dev/null; grep -E '^status|reached|termination|domain' $Q/runs/R7m_STOP/run_status.txt > $E/p4/R7m_STOP.run_status.txt 2>/dev/null
# campaign: matrix + per-run status/monitor/events (monitor gzipped)
cp $Q/analysis/R27_CASE_MATRIX.csv $Q/analysis/r27_matrix_full.json $E/campaign/ 2>/dev/null
for d in $Q/runs/R27_* $Q/runs/B27_* $Q/stitched/R27_*; do [ -d $d ] || continue; n=$(basename $d); [ -d $Q/stitched/$n ] && [ "$(dirname $d)" = "$Q/runs" ] && n=${n}_orig
  mkdir -p $E/campaign/runs/$n; for f in run_status.txt domain_events.csv STITCH.txt MANIFEST.json; do [ -f $d/$f ] && cp $d/$f $E/campaign/runs/$n/; done
  [ -f $d/monitor.csv ] && gzip -c $d/monitor.csv > $E/campaign/runs/$n/monitor.csv.gz; done
# regression
cp $Q/final_r27/summary.txt $E/regression/final27_summary.txt; tail -60 $Q/final_r27/unit_tests.log > $E/regression/unit_tests_tail.log 2>/dev/null; cp $Q/final_r27/pytest.log $E/regression/ 2>/dev/null
cp $W/tmp/unit_tests/summary.json $E/regression/unit_tests_summary.json 2>/dev/null
# operations: guard samples, incidents
cp $Q/guard/samples.tsv $E/operations/guard_samples.tsv; cp $Q/incidents/* $E/operations/ 2>/dev/null; cp $Q/guard/aux_kills.log $Q/guard/pf_alarm.log $E/operations/ 2>/dev/null
# tools (scripts of this round)
cp $S/*.py $S/*.sh $E/tools/ 2>/dev/null; rm -f $E/tools/getprompt.py
cp $Q/guard27.sh $Q/guard27b.sh $Q/slot27b.sh $Q/prio27b.sh $Q/rerun27.sh $Q/resume27.sh $Q/launch27b.sh $Q/seq27.sh $Q/compact27.sh $Q/final27.sh $E/tools/ 2>/dev/null
cd $E && find . -type f | sort | xargs sha256sum > SHA256SUMS
du -sh $E; find $E -type f | wc -l; find $E -type f -size +4M | head
