#!/bin/bash
# R24 P-1.4: qualification of the guard. A test guard instance (own state directory, kill pattern restricted to the test
# run) receives a SIMULATED drop of the available space through guard_test/fake_avail_mb (the real disk is never
# filled). Expected: PREVENTIVE stop (predicted space below floor + checkpoint reserve) that kills only the test run;
# resume.sh continues from the newest atomic restart file; the continuation is compared bit for bit with an
# uninterrupted reference run. Runs through slot.sh (global limits).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R3=$RES/r23/runs; G=$Q/guard_test; W=$Q/analysis/tmp
export BIN24=$RES/bin/prims_f_r24b
mkdir -p $G $W; rm -f $G/STOP_* $G/PAUSE $G/fake_avail_mb
O="time_dim=445.0 checkpoint_interval_s=2.0"
echo 20000 > $G/fake_avail_mb; rm -f $G/STOP_PREVENTIVE $G/STOP_EMERGENCY
GUARD_PERIOD=5 setsid nohup bash $Q/guard24d.sh $G "decks/P14_GUARD_A4.nml" > $G/guard.out 2>&1 < /dev/null &
gp=$!
( bash $Q/jobs/slot3.sh bash $Q/rerun.sh $R3/DOE_C1_CONST P14_GUARD_A4 $O ) &
# wait until the test run has written at least 3 restart files, then simulate the drop
while true; do n=$(ls $Q/runs/P14_GUARD_A4/restart_step*.dat 2>/dev/null | wc -l); pgrep -f "[d]ecks/P14_GUARD_A4.nml" > /dev/null && [ "$n" -ge 3 ] && break; sleep 2; done
echo "$(date -Is) restart files before the drop: $n" > $W/p14_test4.log
echo 5400 > $G/fake_avail_mb
for i in $(seq 1 60); do [ -f $G/STOP_PREVENTIVE ] || [ -f $G/STOP_EMERGENCY ] && break; sleep 1; done
sleep 3
{ ls $G; cat $G/STOP_* 2>/dev/null; tail -4 $G/samples.tsv; echo "test run alive after stop: $(pgrep -fc '[d]ecks/P14_GUARD_A4.nml')";
  echo "production runs alive: $(pgrep -fc '^[^ ]*bin/prims_f')"; grep -a 't(s)=' $Q/runs/P14_GUARD_A4.stdout | tail -1; ls $Q/runs/P14_GUARD_A4/restart_step*.dat | wc -l; } >> $W/p14_test4.log
kill $gp 2>/dev/null; wait
bash $Q/jobs/slot3.sh bash $Q/resume.sh P14_GUARD_A4 P14_GUARD_B4 >> $W/p14_test4.log 2>&1
{ for f in monitor.csv conservation.csv fields.csv boundary_conditions.csv junction_transmission.csv; do
    a=$Q/runs/P14_GUARD_REF/$f; b=$Q/runs/P14_GUARD_B4/$f; [ -f $b ] || continue
    n=$(wc -l < $b); tail -n $((n-1)) $b > $W/b.csv; t0=$(sed -n 2p $b | cut -d, -f1)
    awk -F, -v t="$t0" 'NR>1 && f==0 && $1==t {f=1} f' $a > $W/a.csv
    cmp -s $W/a.csv $W/b.csv && echo "BITWISE $f ($((n-1)) rows from t=$t0)" || echo "DIFF $f"
  done
  cmp -s $Q/runs/P14_GUARD_REF/checkpoint.dat $Q/runs/P14_GUARD_B4/checkpoint.dat && echo "BITWISE checkpoint.dat" || echo "DIFF checkpoint.dat"
  grep termination $Q/runs/P14_GUARD_B4/run_status.txt; } >> $W/p14_test4.log
cat $W/p14_test4.log
