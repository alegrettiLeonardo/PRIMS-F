#!/usr/bin/env python3
"""R27.2 P4.2: first divergence between a release and a debug (-fcheck=all, -O0) run of the same deck.
usage: dr1.py RUN_RELEASE RUN_DEBUG"""
import sys, csv
a, b = sys.argv[1], sys.argv[2]
def rows(p):
    with open(p) as f:
        r = csv.reader(f); h = [x.strip() for x in next(r)]
        return h, [x for x in r if x]
h, A = rows(a + '/steps.csv'); _, B = rows(b + '/steps.csv')
ik = {k: h.index(k) for k in ('step', 'time_s', 'dt_s', 'newton_iterations', 'rejected_steps_total', 'residual_norm')}
first = None
for ra, rb in zip(A, B):
    if ra[1:6] != rb[1:6]:
        first = (ra, rb); break
if first is None:
    print('steps.csv: identical over', min(len(A), len(B)), 'rows'); sys.exit()
ra, rb = first
print('first differing step row: step', ra[0].strip())
for k, i in ik.items(): print('  %-22s release %-26s debug %s' % (k, ra[i].strip(), rb[i].strip()))
# relative difference of the residual norm at the first step where they differ, and the steps before
k = A.index(ra)
for j in range(max(0, k - 3), min(len(A), k + 4)):
    x, y = A[j], B[j]
    print('  step %s: newton %s/%s rejected %s/%s residual %s / %s dt %s / %s' % (x[0].strip(), x[3].strip(), y[3].strip(), x[4].strip(), y[4].strip(), x[5].strip(), y[5].strip(), x[2].strip(), y[2].strip()))
# monitor: first time row where the states differ and the size
hm, MA = rows(a + '/monitor.csv'); _, MB = rows(b + '/monitor.csv')
nd = 0; worst = 0.0
for ma, mb in zip(MA, MB):
    if ma != mb:
        if nd == 0:
            d = []
            for x, y in zip(ma[1:], mb[1:]):
                try:
                    fx, fy = float(x), float(y); d.append(abs(fx - fy) / max(abs(fx), abs(fy), 1e-300))
                except ValueError: d.append(0.0)
            j = max(range(len(d)), key=lambda q: d[q])
            print('monitor: first differing row t =', ma[0].strip(), ' max rel diff %.3e in column %s' % (d[j], hm[j + 1]))
        nd += 1
print('monitor rows differing:', nd, 'of', min(len(MA), len(MB)))
