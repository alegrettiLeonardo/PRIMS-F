#!/bin/bash
# kill the NOT-YET-STARTED job chains of short/diagnostic runs (no run dir yet) and relaunch them, in order, through a
# single priority chain (priority26.sh); then run the 1625 diagnostic the same way.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $S/priority26.sh $Q/priority26.sh; chmod +x $Q/priority26.sh
IDS="qBT_R25 qBT_R26 M26L_T3C11 M26G_T4C09 P16N_BEN P16N_CHEXAL P16N_BHAGWAT X26_P218000 X26_BE_a05 P16_BEN P16_BHAGWAT"
for id in $IDS; do
  [ -e $Q/runs/$id ] && { echo "$id already started: kept"; continue; }
  for p in $(pgrep -f "[j]obs/$id.sh"); do kill -- -$(ps -o pgid= -p $p | tr -d ' ') 2>/dev/null; done
  sleep 1; pgrep -f "[j]obs/$id.sh" > /dev/null && echo "$id: still alive" || echo "$id: dequeued"
done
# the background 1625 diagnostic (waiting in slot26) is stopped by the caller; its binary is already built
for p in $(pgrep -f '[s]lot26.sh LIGHT 20 bash .*D1625_WAVE'); do kill $p; done; pkill -f '[d]iag1625.sh'
sleep 1; pgrep -af 'D1625_WAVE' | grep -v requeue | head -3
cat > $Q/jobs/PRIO_CHAIN.sh <<EOF
#!/bin/bash
cd $Q
run() { local id=\$1 bin=\$2 src=\$3; shift 3; [ -e $Q/runs/\$id ] && return; BIN26=\$bin bash $Q/priority26.sh 20 bash $Q/rerun26.sh \$src \$id "\$@"; echo "\$(date -Is) \$id exit \$?" >> $Q/logs/finished.log; [ -d $Q/runs/\$id ] && bash $Q/compact26.sh $Q/runs/\$id >> $Q/logs/\$id.compact.log 2>&1; }
R25=$RES/bin/prims_f_r25_final; R26=$RES/bin/prims_f_r26a; SRC=$RES/r23/runs/BCREF_E_N51
NH=("riser_front='OFF'" "riser_head_outlet='CELL'" "riser_head_dissolve='OFF'" "riser_head_start='LIST'" "riser_head_exit='NONE'" "initial_u_file=''" time_dim=400.0)
run qBT_R25 \$R25 \$SRC time_dim=60.0 &
run qBT_R26 \$R26 \$SRC time_dim=60.0 &
wait
run D1625_WAVE $RES/bin/prims_f_r26_diag1625 $RES/r23/runs/P11V_FEE_SGR time_dim=67.0 "restart_file='$RES/r23/runs/P11V_FEE_SGR/restart.dat'" "initial_u_file=''"
run X26_P218000 \$R26 $RES/r22/runs/XR_P218000_REF &
run X26_BE_a05 \$R26 $RES/r22/runs/XR_BE_a05 &
run M26L_T3C11 \$R26 $Q/runs/M26_T3C11 "bendiksen_transition='LINEAR'" &
run M26G_T4C09 \$R26 $Q/runs/M26_T4C09 "gas_flux_bound_speed='GAS'" &
run P16N_BEN \$R25 \$SRC "\${NH[@]}" &
run P16N_CHEXAL \$R25 \$SRC closure_riser=5 "\${NH[@]}" &
run P16N_BHAGWAT \$R25 \$SRC closure_riser=3 "\${NH[@]}" &
wait
EOF
setsid nohup bash $Q/jobs/PRIO_CHAIN.sh > $Q/logs/PRIO_CHAIN.log 2>&1 < /dev/null &
sleep 5; pgrep -af '[P]RIO_CHAIN' | head -2; ls $Q/jobs/*.sh | wc -l
