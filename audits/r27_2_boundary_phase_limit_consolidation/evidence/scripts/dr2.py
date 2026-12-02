#!/usr/bin/env python3
"""growth of the release/debug difference of physical monitor variables after the first divergent step"""
import sys, csv, math
a, b = sys.argv[1], sys.argv[2]
def rows(p):
    with open(p) as f:
        r = csv.reader(f); h = [x.strip() for x in next(r)]
        return h, [x for x in r if x]
h, A = rows(a + '/monitor.csv'); _, B = rows(b + '/monitor.csv')
cols = ['p_in_Pa', 'p_riser_base_Pa', 'Ml_riser_kg', 'Mg_riser_kg', 'Ml_kg']
idx = [h.index(c) for c in cols]
t0 = float(A[0][0]); out = []
marks = [0.5, 1, 2, 5, 10, 15, 20, 25, 29.5]
k = 0
for ra, rb in zip(A, B):
    t = float(ra[0]) - t0
    if k < len(marks) and t >= marks[k]:
        d = []
        for i in idx:
            x, y = float(ra[i]), float(rb[i]); d.append(abs(x - y) / max(abs(x), abs(y), 1e-300))
        out.append((t, max(d)))
        k += 1
print('columns:', cols)
print('  '.join('t+%.1f:%.1e' % o for o in out))
# exponential growth rate between first and last nonzero marks
nz = [o for o in out if o[1] > 0]
if len(nz) >= 2:
    print('apparent growth rate %.2f 1/s (e-folding %.2f s)' % ((math.log(nz[-1][1]) - math.log(nz[0][1])) / (nz[-1][0] - nz[0][0]), (nz[-1][0] - nz[0][0]) / (math.log(nz[-1][1]) - math.log(nz[0][1]))))
