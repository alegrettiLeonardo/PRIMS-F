#!/bin/bash
# R25 P-1.4 continuation of p14test5.sh (that script stopped on a quoting error AFTER the simulated drop):
# report the stop, resume the killed test run from its newest atomic restart file, compare with the R24 reference.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; G=$Q/guard_test; W=$Q/analysis/p14; REF=$RES/r24/runs/P14_GUARD_REF
export BIN25=$RES/bin/prims_f_r24_final
{ echo "== state after the simulated drop"; ls $G; cat $G/STOP_* 2>/dev/null; tail -3 $G/samples.tsv
  echo "test run alive: $(pgrep -fc '[d]ecks/P14_GUARD_A5.nml')"; echo "test guard instance alive: $(pgrep -fc '[g]uard25.sh .*guard_test')"
  echo "production guard alive: $(pgrep -fc '[g]uard25.sh .*r25/guard bin')"
  grep -a 't(s)=' $Q/runs/P14_GUARD_A5.stdout 2>/dev/null | tail -1; echo "restart files: $(ls $Q/runs/P14_GUARD_A5/restart_step*.dat | wc -l)"
  grep -E 'termination' $Q/runs/P14_GUARD_A5/run_status.txt 2>/dev/null || echo "A5 run_status: no termination line (killed)"; } >> $W/p14_test5.log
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
