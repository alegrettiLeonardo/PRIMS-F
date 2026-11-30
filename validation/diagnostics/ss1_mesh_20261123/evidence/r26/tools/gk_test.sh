#!/bin/bash
# R26 P-1.6: guard -> preventive kill -> restart -> bitwise continuation. Runs detached (call via gk_launch.sh).
# REF: uninterrupted 120 s; A: same deck killed by a TEST guard (fake C: value lowered once A passed 70 s simulated);
# B: resume of A from its last restart.dat (checkpoint every 10 simulated s). Verdict: rows of B (t > restart time)
# identical to REF for monitor/conservation/front/riser_front/global_balance (last row and *_residual_cum excluded).
set -u; exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; T=$Q/guard_test; V=$T/VERDICT.txt
SRC=$RES/r23/runs/T2_F_dt0.0625
OV=(time_dim=120.0 checkpoint_interval_s=10.0 "spatial_reconstruction='MUSCL'" "muscl_limiter='VANLEER'")
rm -f $T/fake_avail_mb $T/STOP_* $T/GUARD_EXIT; echo "start $(date -Is)" > $V
bash $Q/rerun26.sh $SRC qGK_REF "${OV[@]}" &
echo 20000 > $T/fake_avail_mb
GUARD_PERIOD=5 setsid nohup bash $Q/guard26.sh $T qGK_A > $T/guard.out 2>&1 < /dev/null &
gp=$!; sleep 6
bash $Q/rerun26.sh $SRC qGK_A "${OV[@]}" &
ap=$!
# wait until A is past 70 s simulated, then lower the fake C: value below FLOOR+CKPT+rate margin
for i in $(seq 1 600); do
  t=$(tail -1 $Q/runs/qGK_A/steps.csv 2>/dev/null | awk -F, '{print $2+0}'); awk -v t="${t:-0}" 'BEGIN{exit !(t>70)}' && break; sleep 2
done
echo "A at t=$t s: fake C: -> 5500 MB at $(date -Is)" >> $V; echo 5500 > $T/fake_avail_mb
wait $ap; echo "A exit $? ; guard stop file: $(cat $T/STOP_PREVENTIVE 2>/dev/null)" >> $V
kill $gp 2>/dev/null; wait
grep -a -m1 -E 'termination|status' $Q/runs/qGK_A/run_status.txt >> $V 2>/dev/null || echo "A: no run_status (killed)" >> $V
ls -la $Q/runs/qGK_A/restart.dat >> $V
bash $Q/resume26.sh $Q/runs/qGK_A qGK_B >> $V 2>&1
python3 - "$Q/runs" >> $V <<'EOF'
import sys, os
R = sys.argv[1]
def rows(run, name):
    p = os.path.join(R, run, name)
    if not os.path.exists(p): return None, None
    L = open(p).read().splitlines()
    return L[0].split(','), L[1:-1]          # last row = step truncated to time_dim: excluded
ok = True
for name in ('monitor.csv', 'conservation.csv', 'front.csv', 'riser_front.csv', 'global_balance.csv', 'steps.csv'):
    h, ref = rows('qGK_REF', name); hb, b = rows('qGK_B', name)
    if ref is None or b is None: print(f"{name}: missing"); continue
    keep = [i for i, c in enumerate(h) if not c.endswith('_residual_cum') and not c.startswith(('cpu', 'wall'))]
    ti = h.index('time_s')
    key = lambda r: r.split(',')
    refm = {}
    for r in ref:
        f = key(r); refm.setdefault(f[ti], []).append([f[i] for i in keep if i < len(f)])
    n = same = 0; first_bad = None
    for r in b:
        f = key(r); v = [f[i] for i in keep if i < len(f)]
        n += 1
        if v in refm.get(f[ti], []): same += 1
        elif first_bad is None: first_bad = f[ti]
    t0 = key(b[0])[ti] if b else '-'
    print(f"{name}: B rows {n} from t={t0}, identical to REF {same}" + ('' if same == n else f"  FIRST DIFF t={first_bad}"))
    ok &= (n > 0 and same == n)
print("RESULT", "PASS" if ok else "FAIL")
EOF
echo "end $(date -Is)" >> $V
