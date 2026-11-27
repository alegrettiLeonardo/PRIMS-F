#!/bin/bash
# R24 phase 6: resume the convergence run killed at 09:26 (H2, binary r23_final as its source) and redo the guard
# interruption test (A4/B4) with the production guard semantics; launches through slot3.sh.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24
BIN24=$RES/bin/prims_f_r23_final bash $Q/jobs/slot3.sh bash $Q/resume.sh H2_F_N101_dt0.03125 H2_F_N101_dt0.03125_R &
sleep 60
bash $Q/jobs/p14test4.sh > $Q/logs/p14test4.out 2>&1
wait; date > $Q/jobs/phase6.DONE
