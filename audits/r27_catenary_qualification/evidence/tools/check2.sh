#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
echo "== R7w_LIM18"; grep -E '^status=|reached|termination' $Q/fruns/R7w_LIM18/run_status.txt 2>/dev/null || echo "no run_status (killed?)"; tail -1 $Q/fruns/R7w_LIM18/monitor.csv 2>/dev/null | cut -d, -f1
echo "== D6 ACOUSTIC release"; d=$Q/fruns/R7d_r27_final; tail -3 $d/junction_transmission.csv | cut -d, -f1,5,10,11,12; cat $d/last_rejected_iteration.txt 2>/dev/null | tr '\n' ' '; echo
echo "== D6 ACOUSTIC debug"; ls $Q/fruns | grep R7d; grep -E '^status=|reached' $Q/fruns/R7d_r27_final_check_all/run_status.txt 2>/dev/null
echo "== P0 contract release default FLUX (r27p0b, BDF2 C_BDF2)"; grep -E '^status=|reached' $Q/p0_restart_final2/new_BDF2/runs/C_BDF2/run_status.txt; awk -F, '$10+0>0' $Q/p0_restart_final2/new_BDF2/runs/C_BDF2/junction_transmission.csv | cut -d, -f1,5,10,11 | head -3
echo "== R27 dirs without run_status"; for d in $Q/runs/R27_* $Q/runs/B27_*; do [ -f $d/run_status.txt ] || echo "$(basename $d) t=$(tail -1 $d/monitor.csv | cut -d, -f1) restart=$( [ -f $d/restart.dat ] && echo yes || echo no)"; done
