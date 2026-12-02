#!/bin/bash
R=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/p0_restart_final2/new_BDF2
tail -4 $R/DBG_BDF2.log; ls $R/runs | grep DBG
grep -E '^status=|reached|termination|last_rejection' $R/runs/DBG_BDF2/run_status.txt 2>/dev/null
grep -a -v 'array temporary' $R/runs/DBG_BDF2.stdout 2>/dev/null | grep -a -i -E 'error|trap|signal|backtrace|stop|runtime' | sort | uniq -c | head -10
tail -3 $R/runs/DBG_BDF2.stdout 2>/dev/null | cut -c1-200
cat $R/runs/DBG_BDF2.guard.log 2>/dev/null | tail -3
