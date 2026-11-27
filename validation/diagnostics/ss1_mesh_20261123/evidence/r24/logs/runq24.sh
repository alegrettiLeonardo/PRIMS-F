#!/bin/bash
# usage: runq24.sh NAME NPAR     jobs/NAME.list lines: "EST_MB HEAVY|LIGHT /path/job.sh"
# At most NPAR jobs at a time and at most ONE heavy job; a job starts only when the guard publishes a budget >= its
# estimate and there is no PAUSE/STOP. Each running job registers its estimate in guard/running/<pid>.est_mb.
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24; G=$Q/guard; mkdir -p $G/running
while read -r est kind j; do
  [ -z "$j" ] && continue
  while true; do
    [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ] && exit 1
    for f in $G/running/*.est_mb; do [ -f "$f" ] || continue; p=$(basename $f .est_mb); kill -0 $p 2>/dev/null || rm -f $f $G/running/$p.heavy; done
    n=$(ls $G/running/*.est_mb 2>/dev/null | wc -l); h=$(ls $G/running/*.heavy 2>/dev/null | wc -l)
    b=$(cat $G/LAUNCH_BUDGET_MB 2>/dev/null || echo -1); sl=$(cat $G/VHDX_SLACK_MB 2>/dev/null || echo 0)
    # the job's bytes land in the ext4 slack of the VHDX (no C: growth) or must fit in the C: budget
    if [ $n -lt $2 ] && [ ! -f $G/PAUSE ] && [ $b -ge 0 ] && { [ $est -le $sl ] || [ $est -le $b ]; } && { [ "$kind" != HEAVY ] || [ $h = 0 ]; }; then break; fi
    sleep 20
  done
  setsid bash $j > /dev/null 2>&1 < /dev/null &
  pid=$!; echo $est > $G/running/$pid.est_mb; [ "$kind" = HEAVY ] && touch $G/running/$pid.heavy
  echo "$(date +%H:%M:%S) launched $j pid $pid est $est $kind" >> $Q/jobs/$1.launch.log
  sleep 5
done < $Q/jobs/$1.list
while ls $G/running/*.est_mb > /dev/null 2>&1; do
  for f in $G/running/*.est_mb; do [ -f "$f" ] || continue; p=$(basename $f .est_mb); kill -0 $p 2>/dev/null || rm -f $f $G/running/$p.heavy; done; sleep 30; done
date > $Q/jobs/$1.DONE
