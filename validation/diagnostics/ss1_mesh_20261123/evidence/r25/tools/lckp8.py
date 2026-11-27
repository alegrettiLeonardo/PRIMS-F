"""S6_LCKP8: P_b minima, riser liquid lost per cycle and P_s extrema lags (diagnose the 0.52 median)."""
import sys
import numpy as np
d = sys.argv[1]
with open(d + '/monitor.csv') as f:
    h = f.readline().strip().split(',')
m = np.genfromtxt(d + '/monitor.csv', delimiter=',', skip_header=1)
c = {k: m[:, i] for i, k in enumerate(h)}
t = c['time_s']; w = (t >= 600) & (t <= 1014)
t, pb, ml, ps = t[w], c['p_riser_base_Pa'][w] / 1e5, c['Ml_riser_kg'][w], c['p_separator_Pa'][w] / 1e5
idx = []
for i in np.argsort(pb):
    if all(abs(t[i] - t[j]) > 40 for j in idx):
        idx.append(i)
    if len(idx) > 60:
        break
idx = sorted(i for i in idx if pb[i] < np.percentile(pb, 25) and t[0] + 5 < t[i] < t[-1] - 5)
for k in idx:
    a = (t >= t[k] - 40) & (t <= t[k]); b = (t >= t[k]) & (t <= t[k] + 20)
    print('min t=%.2f Pb=%.4f  Ml max(-40s)=%.3f min(+20s)=%.3f lost=%.3f  Ml range in window %.3f..%.3f' % (t[k], pb[k], ml[a].max(), ml[b].min(), (ml[a].max() - ml[b].min()) / ml[a].max(), ml[a].min(), ml[a].max()))
print('Ml_riser overall %.3f .. %.3f; Ps %.4f .. %.4f' % (ml.min(), ml.max(), ps.min(), ps.max()))
bad = np.where(np.abs(np.diff(ml)) > 2.0)[0]
print('jumps >2 kg between rows:', [(float(t[i]), float(ml[i]), float(ml[i + 1])) for i in bad[:10]])
