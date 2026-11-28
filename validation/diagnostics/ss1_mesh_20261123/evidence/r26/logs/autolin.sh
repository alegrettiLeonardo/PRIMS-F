#!/bin/bash
# R26: for every finished STEP map case (M26_*) that stopped with the outlet cell at Fr_j = 3.5 +- 1e-3 (Bendiksen
# no-root band of the printed eqs.), queue the same case with bendiksen_transition='LINEAR' (priority launcher).
# Decision rule fixed here, before the LINEAR results: |Fr_out(last monitor row) - 3.5| < 1e-3 and not COMPLETED.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; LOG=$Q/logs/autolin.log
end=$(( $(date +%s) + ${1:-14} * 3600 ))
while [ $(date +%s) -lt $end ]; do
  for st in $Q/runs/M26_T*/run_status.txt; do
    [ -f "$st" ] || continue; d=$(dirname $st); id=$(basename $d); lid=M26L_${id#M26_}
    [ -e $Q/runs/$lid ] || [ -e $Q/jobs/AUTO_$lid.sh ] && continue
    grep -q '^termination_reason=COMPLETED' $st && continue
    fr=$(tail -1 $d/monitor.csv | awk -F, '{printf "%.6f", ($11+$12)/sqrt(9.81*0.05254)}')
    awk -v f=$fr 'BEGIN{exit !(f > 3.499 && f < 3.501)}' || { echo "$(date -Is) $id not a Fr=3.5 stop (Fr_out $fr)" >> $LOG; touch $Q/jobs/AUTO_$lid.sh; continue; }
    cat > $Q/jobs/AUTO_$lid.sh <<EOF
#!/bin/bash
cd $Q
BIN26=$RES/bin/prims_f_r26a bash $Q/priority26.sh 150 bash $Q/rerun26.sh $d $lid "bendiksen_transition='LINEAR'"
echo "\$(date -Is) $lid exit \$?" >> $Q/logs/finished.log
[ -d $Q/runs/$lid ] && bash $Q/compact26.sh $Q/runs/$lid >> $Q/logs/$lid.compact.log 2>&1
EOF
    setsid nohup bash $Q/jobs/AUTO_$lid.sh > $Q/logs/AUTO_$lid.log 2>&1 < /dev/null &
    echo "$(date -Is) $id stopped at Fr_out $fr -> queued $lid" >> $LOG
  done
  sleep 60
done
