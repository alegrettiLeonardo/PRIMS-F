#!/bin/bash
# unit tests (full suite) on the current worktree + BDF2 coupled-balance check with r24c
exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24; R3=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r23/runs
cd $W; nice python3 scripts/run_unit_tests.py > $Q/logs/unit_r24c.log 2>&1; tail -3 $Q/logs/unit_r24c.log
export BIN24=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/bin/prims_f_r24c
SEP="\"separator_model='DYNAMIC'\" separator_volume_m3=0.5 separator_liquid_m3=0.25 separator_level_tau_s=20.0"
FEED="\"gas_feed_model='VALVE'\" feed_pressure_Pa=4.0e5"
eval bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/T2_F_dt0.0625 cRS_F time_dim=830.0 "\"restart_file='$R3/T2_F_dt0.0625/restart.dat'\"" "\"initial_u_file=''\"" "\"restart_write='ALL'\"" checkpoint_interval_s=5.0 $SEP $FEED
grep -E "termination|equipment_balance" $Q/runs/cRS_F/run_status.txt
cmp <(cut -d, -f1-22 $Q/runs/cRS_F/equipment.csv) <(cut -d, -f1-22 $Q/runs/qRS_F/equipment.csv) && echo "states identical to r24a (columns 1-22)"
for f in monitor.csv fields.csv conservation.csv; do cmp -s $Q/runs/cRS_F/$f $Q/runs/qRS_F/$f && echo "BITWISE r24c vs r24a $f" || echo "DIFF $f"; done
