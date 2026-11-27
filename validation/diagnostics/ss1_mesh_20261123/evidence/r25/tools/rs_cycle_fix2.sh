#!/bin/bash
# R25 P0.2 restart-through-cycle: global_balance.csv semantics + riser head exits and remap events in each continuation
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R=$Q/runs/E6_LCPC; W=$Q/analysis/rs_cycle
echo "== global_balance header"; head -1 $R/global_balance.csv | cut -c1-400
t0=$(sed -n 2p $Q/runs/RSC1/global_balance.csv | cut -d, -f1)
echo "RSC1 first row:"; sed -n 2p $Q/runs/RSC1/global_balance.csv | cut -c1-300
echo "E6 same step:"; awk -F, -v t="$t0" '$1==t' $R/global_balance.csv | cut -c1-300
{
for k in 1 2 3 4; do b=$Q/runs/RSC$k
  n=$(($(wc -l < $b/riser_head_exit.csv)-1))
  # rows of the continuation's riser_head_exit.csv must appear verbatim in E6's file
  miss=0; tail -n +2 $b/riser_head_exit.csv | while IFS= read -r l; do grep -qxF "$l" $R/riser_head_exit.csv || echo MISSING; done > $W/miss.txt; miss=$(grep -c MISSING $W/miss.txt)
  ex=$(awk -F, 'NR>1{s+=($(NF-1)!=0||$NF!=0)} END{print s+0}' $b/equipment.csv)
  echo "RSC$k riser head exits in the continuation: $n (all found verbatim in E6: $([ $miss = 0 ] && echo yes || echo NO $miss)); equipment rows with exit-remap mass: $ex"
  # global balance: compare increments relative to the first row (accumulators restart at zero in each run)
done
} | tee -a $W/summary.txt
python3 - "$R/global_balance.csv" "$Q/runs/RSC1/global_balance.csv" <<'EOF'
import sys, numpy as np
def rd(p):
    h = open(p).readline().strip().split(',')
    return h, np.genfromtxt(p, delimiter=',', skip_header=1)
h, a = rd(sys.argv[1]); _, b = rd(sys.argv[2])
i0 = np.where(a[:, 0] == b[0, 0])[0][0]; n = len(b) - 1
A = a[i0:i0 + n]; B = b[:n]
for j, k in enumerate(h):
    d = np.abs(A[:, j] - B[:, j]).max()
    dd = np.abs((A[:, j] - A[0, j]) - (B[:, j] - B[0, j])).max()
    print('%-28s max|diff| %.3e   max|diff of increments from row 1| %.3e' % (k, d, dd))
EOF
