#!/usr/bin/env python3
"""first DISCRETE difference (dt, Newton iterations, rejections) between release and debug, and the events around it"""
import sys, csv, os
a, b = sys.argv[1], sys.argv[2]
def rows(p):
    with open(p) as f:
        r = csv.reader(f); h = [x.strip() for x in next(r)]
        return h, [x for x in r if x]
h, A = rows(a + '/steps.csv'); _, B = rows(b + '/steps.csv')
ndiff_it = 0; first = None
for ra, rb in zip(A, B):
    if ra[2].strip() != rb[2].strip() or ra[4].strip() != rb[4].strip():
        first = (ra, rb); break
    if ra[3].strip() != rb[3].strip(): ndiff_it += 1
t0 = float(A[0][1])
print('steps with a different Newton-iteration count before the first dt/rejection difference: %d' % ndiff_it)
if first:
    ra, rb = first
    print('first dt or rejection difference at step %s, t-t0 = %.4f s: dt %s / %s  rejected %s / %s' % (ra[0].strip(), float(ra[1]) - t0, ra[2].strip(), rb[2].strip(), ra[4].strip(), rb[4].strip()))
    tf = float(ra[1])
    for fn in ('riser_front.csv', 'front.csv', 'domain_events.csv'):
        for side, d in (('release', a), ('debug', b)):
            p = os.path.join(d, fn)
            if not os.path.exists(p): continue
            with open(p) as f:
                r = csv.reader(f); hh = [x.strip() for x in next(r)]
                it = hh.index('time_s'); ev = [x for x in r if x and abs(float(x[it]) - tf) < 0.3]
            ev = [x for x in ev if (len(x) > 2 and x[2].strip() not in ('0', '0.0'))]
            if ev: print('  %s %s near the step: %s' % (side, fn, [','.join(y.strip() for y in x[:6]) for x in ev[:3]]))
