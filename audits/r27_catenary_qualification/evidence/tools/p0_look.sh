#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/p0_restart
R=$Q/old_BDF2/runs
head -1 $R/C_BDF2/steps.csv
diff <(cut -d, -f1-3 $R/C_BDF2/steps.csv) <(cut -d, -f1-3 $R/C2_BDF2/steps.csv) | head -3; echo "steps cols1-3 diff rc=$?"
diff $R/C_BDF2/steps.csv $R/C2_BDF2/steps.csv | head -4
echo "== junction_transmission diff"
diff $R/C_BDF2/junction_transmission.csv $R/C2_BDF2/junction_transmission.csv | head -6
diff $R/C_BDF2/junction_transmission.csv $R/C2_BDF2/junction_transmission.csv | grep -c '^<'
echo "== BE junction_transmission D1"; cmp $Q/old_BE/runs/C_BE/junction_transmission.csv $Q/old_BE/runs/C2_BE/junction_transmission.csv && echo same
echo "== D3 BDF2 junction diff (restart after 104)"
k=104; awk -F, 'NR>1' $R/RM_BDF2/junction_transmission.csv | head -2; t=$(awk -F, -v k=$k '$1==k{print $2}' $R/C_BDF2/steps.csv); echo "t=$t"
awk -F, -v t=$t 'NR>1&&$1+0>t+1e-12' $R/C_BDF2/junction_transmission.csv | head -2
ls $R/CH1_BDF2/ | grep restart_step | tail -3
