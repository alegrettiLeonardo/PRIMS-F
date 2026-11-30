#!/bin/bash
# move G26_E_N51 (GAS, default Jacobian: direct comparison for G26X_E_N51) to the priority chain
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26
id=G26_E_N51
[ -e $Q/runs/$id ] && { echo "$id already started"; exit 0; }
for p in $(pgrep -f "[j]obs/$id.sh"); do kill -- -$(ps -o pgid= -p $p | tr -d ' ') 2>/dev/null; done
sleep 1; pgrep -f "[j]obs/$id.sh" > /dev/null && echo "$id: still alive" || echo "$id: dequeued from slot26"
cat > $Q/jobs/PRIO_G26.sh <<EOF
#!/bin/bash
cd $Q
id=$id; [ -e $Q/runs/\$id ] && exit 0
BIN26=$RES/bin/prims_f_r26a bash $Q/priority26.sh 60 bash $Q/rerun26.sh $RES/r23/runs/BCREF_E_N51 \$id "gas_flux_bound_speed='GAS'" time_dim=650.0
echo "\$(date -Is) \$id exit \$?" >> $Q/logs/finished.log
[ -d $Q/runs/\$id ] && bash $Q/compact26.sh $Q/runs/\$id >> $Q/logs/\$id.compact.log 2>&1
EOF
setsid nohup bash $Q/jobs/PRIO_G26.sh > $Q/logs/PRIO_G26.log 2>&1 < /dev/null &
sleep 3; pgrep -af '[P]RIO_G26' | head -2
du -sh $Q/runs/G26X_E_N51 $Q; ls $Q/runs/G26X_E_N51/restart_step*.dat | wc -l
grep -a 'restart_write\|checkpoint_interval' $RES/r23/runs/BCREF_E_N51/*.nml | head
df -h / | tail -1
