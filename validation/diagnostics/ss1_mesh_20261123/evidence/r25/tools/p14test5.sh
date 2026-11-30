#!/bin/bash
# R25 P-1.4: guard25 qualification. Test guard instance (own state dir, kill pattern restricted to the test run) gets a
# SIMULATED drop via guard_test/fake_avail_mb (the real disk is never filled). Expected: PREVENTIVE stop of the test
# run only; resume.sh continues from the newest atomic restart file; continuation compared bit for bit with the
# uninterrupted R24 reference P14_GUARD_REF (same deck, solver path identical in prims_f_r24_final).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R3=$RES/r23/runs; G=$Q/guard_test; W=$Q/analysis/p14; REF=$RES/r24/runs/P14_GUARD_REF
export BIN25=$RES/bin/prims_f_r24_final
mkdir -p $G $W
O="time_dim=445.0 checkpoint_interval_s=2.0"
echo 20000 > $G/fake_avail_mb
GUARD_PERIOD=5 setsid nohup bash $Q/guard25.sh $G "decks/P14_GUARD_A5.nml" > $G/guard.out 2>&1 < /dev/null &
gp=$!
( bash $Q/slot25.sh LIGHT bash $Q/rerun.sh $R3/DOE_C1_CONST P14_GUARD_A5 $O ) &
while true; do n=$(ls $Q/runs/P14_GUARD_A5/restart_step*.dat 2>/dev/null | wc -l); pgrep -f "[d]ecks/P14_GUARD_A5.nml" > /dev/null && [ "$n" -ge 3 ] && break; sleep 2; done
echo "$(date -Is) restart files before the simulated drop: $n" > $W/p14_test5.log
echo 5400 > $G/fake_avail_mb
for i in $(seq 1 60); do [ -f $G/STOP_PREVENTIVE ] || [ -f $G/STOP_EMERGENCY ] && break; sleep 1; done
sleep 3
{ ls $G; cat $G/STOP_* 2>/dev/null; tail -3 $G/samples.tsv; echo "test run alive after stop: $(pgrep -fc '[d]ecks/P14_GUARD_A5.nml')";
  echo "other solver processes alive: $(pgrep -fc '^[^ ]*bin/prims_f')"; echo "guard test instance alive: $(kill -0 $gp 2>/dev/null && echo yes || echo no (exited after stop, by design))";
  grep -a 't(s)=' $Q/runs/P14_GUARD_A5.stdout 2>/dev/null | tail -1; ls $Q/runs/P14_GUARD_A5/restart_step*.dat | wc -l; } >> $W/p14_test5.log
wait
bash $Q/slot25.sh LIGHT bash $Q/resume.sh $Q/runs/P14_GUARD_A5 P14_GUARD_B5 >> $W/p14_test5.log 2>&1
{ for f in monitor.csv conservation.csv fields.csv boundary_conditions.csv junction_transmission.csv; do
    a=$REF/$f; b=$Q/runs/P14_GUARD_B5/$f; [ -f $b ] || continue
    n=$(wc -l < $b); tail -n $((n-1)) $b > $W/b.csv; t0=$(sed -n 2p $b | cut -d, -f1)
    awk -F, -v t="$t0" 'NR>1 && f==0 && $1==t {f=1} f' $a > $W/a.csv
    cmp -s $W/a.csv $W/b.csv && echo "BITWISE $f ($((n-1)) rows from t=$t0)" || echo "DIFF $f"
  done
  cmp -s $REF/checkpoint.dat $Q/runs/P14_GUARD_B5/checkpoint.dat && echo "BITWISE checkpoint.dat" || echo "DIFF checkpoint.dat"
  grep termination $Q/runs/P14_GUARD_B5/run_status.txt; } >> $W/p14_test5.log
cat $W/p14_test5.log
