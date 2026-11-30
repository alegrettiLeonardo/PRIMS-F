#!/usr/bin/env python3
"""R27.1 - locate the states of smallest eigenvalue spread of the exploratory gas-limit extension (B1984/DOWN + Shi B=0.5).
usage: mono_loc.py OUT_CSV"""
import sys, os, math, csv, types
import numpy as np
os.environ['MONO_A'] = 'skip'
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import r271_closure as rc
from r271_closure import Variant, pencil
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mono_lim.py')).read()
a0 = src.index('def gext'); a1 = src.index('alphas = np.concatenate')
ns = dict(rc=rc, math=math, np=np, pencil=pencil); exec(src[a0:a1], ns); cls = ns['cls']
P = 2.0e5; vref = math.sqrt(rc.G * rc.D)
alphas = np.concatenate([np.arange(0.02, 0.90, 0.02), np.arange(0.90, 0.99, 0.005), [0.99, 0.995, 0.999]])
frs = np.linspace(-6, 6, 121); rows = []
for blend in ('SMOOTH', 'VBHERM'):
    v = Variant('B1984', blend, downflow='B1984')
    for thd in (15, 45, 75, 90):
        th = math.radians(thd); L = []
        for a in alphas:
            for x in frs:
                eps, cx, lam, g0, c = cls(v, a, x * vref, th, P, 0.5)
                lr = np.sort(lam.real)
                L.append((0.5 * (lr[2] - lr[0]), min(lr[1] - lr[0], lr[2] - lr[1]), a, x, eps, cx, lr, g0))
        L.sort(key=lambda t: t[0])
        nlow = sum(1 for t in L if t[0] < 10.0)
        for t in L[:3]:
            rows.append(dict(variant=v.name, theta_deg=thd, alpha=round(float(t[2]), 4), Fr=round(float(t[3]), 3), half_spread_m_s=t[0], min_gap_m_s=t[1],
                             eps_over_rl=t[4], complex=int(t[5]), lam1=t[6][0], lam2=t[6][1], lam3=t[6][2], u_g=t[7], states_half_spread_below_10=nlow))
        t = L[0]; print('%s th %2d: min half-spread %.3f at alpha %.3f Fr %+.2f eps %.4f lam %s ug %.3f; states < 10 m/s: %d; alphas of those: %s' % (
            v.name, thd, t[0], t[2], t[3], t[4], np.array2string(t[6], precision=3), t[7], nlow, sorted(set(round(float(q[2]), 3) for q in L if q[0] < 10.0))[:8]))
with open(sys.argv[1], 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
