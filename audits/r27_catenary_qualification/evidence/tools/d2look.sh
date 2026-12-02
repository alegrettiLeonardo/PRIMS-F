#!/bin/bash
R=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/p0_restart/new_BE
tail -5 $R/R0_BE.log; ls $R/runs/ | grep R0_BE; tail -8 $R/runs/R0_BE.stdout 2>/dev/null; cat $R/runs/R0_BE/run_status.txt 2>/dev/null | head -8
