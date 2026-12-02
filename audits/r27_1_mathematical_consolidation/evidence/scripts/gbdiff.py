#!/usr/bin/env python3
"""Which columns of a step-indexed CSV differ between a continuous run and a run restarted after step K.
usage: gbdiff.py CONTINUOUS.csv RESTARTED.csv K"""
import sys, csv
k = int(sys.argv[3])
def rows(p, kmin):
    with open(p) as f:
        rd = csv.reader(f); h = [x.strip() for x in next(rd)]
        return h, [r for r in rd if r and r[0].strip().lstrip('-').isdigit() and int(r[0]) > kmin]
h, a = rows(sys.argv[1], k); _, b = rows(sys.argv[2], -1)
print('rows continuous after step %d: %d; restarted: %d' % (k, len(a), len(b)))
d = {}
for ra, rb in zip(a, b):
    for i, (x, y) in enumerate(zip(ra, rb)):
        if x != y:
            try: v = abs(float(x) - float(y))
            except ValueError: v = float('nan')
            d[h[i]] = (d.get(h[i], (0, 0.0))[0] + 1, max(d.get(h[i], (0, 0.0))[1], v))
print('columns that differ (count, max abs difference):', d if d else 'none')
