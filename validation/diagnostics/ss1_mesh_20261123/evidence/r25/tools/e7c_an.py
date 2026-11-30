"""E7c: limit cycle check (P_b minima over 414-1014 s), inlet gas flow fluctuation and phase vs the P_b minimum,
feed volume pressure; compared with E6 and with the digitized BBN Fig. 10 gas flow (if present).
usage: e7c_an.py RUN_E7C RUN_E6 FIG10_DIR"""
import os, sys
import numpy as np


def rd(p):
    return np.genfromtxt(p, delimiter=',', names=True)


def minima(t, v, sep=40.0):
    idx = []
    for i in np.argsort(v):
        if all(abs(t[i] - t[j]) > sep for j in idx):
            idx.append(i)
        if len(idx) > 60:
            break
    return sorted(i for i in idx if v[i] < np.percentile(v, 25) and t[0] + 5 < t[i] < t[-1] - 5)


for d in sys.argv[1:3]:
    m = rd(d + '/monitor.csv'); t = m['time_s']; pb = m['p_riser_base_Pa'] / 1e5
    mi = minima(t, pb)
    print('==', os.path.basename(d), 'P_b minima (t, bar):', [(round(float(t[i]), 2), round(float(pb[i]), 4)) for i in mi])
    print('   intervals:', np.round(np.diff(t[mi]), 2))
    w = t >= 600; g = m['mdot_g_in_kg_s']
    print('   mdot_g_in 600-1014: mean %.4e min %.4e max %.4e rel p-p %.3f' % (g[w].mean(), g[w].min(), g[w].max(), (g[w].max() - g[w].min()) / g[w].mean()))
    lags = []
    for i in mi:
        if t[i] < 600:
            continue
        sel = (t >= t[i] - 35) & (t <= t[i] + 35)
        lags.append((float(t[sel][np.argmax(g[sel])] - t[i]), float(t[sel][np.argmin(g[sel])] - t[i]), float(g[sel].max() / g[w].mean() - 1)))
    print('   per cycle (lag of max gas inflow, lag of min, max/mean-1):', [tuple(round(x, 2) for x in l) for l in lags])
    try:
        e = rd(d + '/equipment.csv'); we = e['time_s'] >= 600
        print('   p_feed %.0f..%.0f Pa, p_inlet %.0f..%.0f Pa, supply %.4e' % (e['p_feed_Pa'][we].min(), e['p_feed_Pa'][we].max(), e['p_inlet_Pa'][we].min(), e['p_inlet_Pa'][we].max(), e['mg_supply_kg_s'][we].mean()))
    except Exception as ex:
        print('   equipment:', ex)
f10 = sys.argv[3]
print('fig10 files:', sorted(os.listdir(f10)))
for f in sorted(os.listdir(f10)):
    if 'Q' in f or 'gas' in f.lower():
        q = rd(os.path.join(f10, f)); pbx = rd(os.path.join(f10, 'bbn2010_fig10_P_b_bar.csv'))
        tm = pbx['t_s'][np.argmin(pbx['value'])]
        print(f, 'mean %.4g min %.4g max %.4g rel p-p %.3f; max at %.1f s from P_b min' % (q['value'].mean(), q['value'].min(), q['value'].max(), np.ptp(q['value']) / q['value'].mean(), q['t_s'][np.argmax(q['value'])] - tm))
