"""Digitized BBN 2010 Fig. 10: per-cycle lag of the Q_g0 maximum and minimum relative to each P_b minimum, and the
Q_g0 excursion (max/mean - 1, min/mean - 1) in the +-35 s window. usage: exp_qg.py FIG10_DIR"""
import sys
import numpy as np
f = sys.argv[1]
pb = np.genfromtxt(f + '/bbn2010_fig10_P_b_bar.csv', delimiter=',', names=True)
q = np.genfromtxt(f + '/bbn2010_fig10_Q_g0_L_s.csv', delimiter=',', names=True)
t, v = pb['t_s'], pb['value']
idx = []
for i in np.argsort(v):
    if all(abs(t[i] - t[j]) > 40 for j in idx):
        idx.append(i)
idx = sorted(i for i in idx if v[i] < np.percentile(v, 25))
mean = q['value'].mean()
print('P_b minima:', [(round(float(t[i]), 1), round(float(v[i]), 3)) for i in idx], 'intervals', np.round(np.diff(t[idx]), 1))
for i in idx:
    s = (q['t_s'] >= t[i] - 35) & (q['t_s'] <= t[i] + 35)
    if s.sum() < 5:
        continue
    qs, ts = q['value'][s], q['t_s'][s]
    print('min at %.1f s: Q_g max lag %+.1f s (%+.0f %%), min lag %+.1f s (%+.0f %%)' % (t[i], ts[np.argmax(qs)] - t[i], 100 * (qs.max() / mean - 1), ts[np.argmin(qs)] - t[i], 100 * (qs.min() / mean - 1)))
print('Q_g0 mean %.4f L/s, rel p-p %.2f' % (mean, np.ptp(q['value']) / mean))
