#!/usr/bin/env python3
"""R27.8: summary of the four H4 residual grids (h4scan.csv of prims_f_r278_fdiag) around the failing iterate:
evaluable range, smallest max(|r1|,|r2|), sign counts and the largest jump of r1 along p_L (max/median of |dr1|).
usage: r278_h4_grid_summary.py FDIAG_DIR"""
import re, sys
import numpy as np


def ff(s):  # Fortran drops the E for 3-digit exponents (1.79+308)
    return float(re.sub(r'(\d)([+-]\d{3})$', r'\1e\2', s.strip()))

O = sys.argv[1]
qf = None; R = []
for l in open(O + '/h4scan.csv'):
    if l.startswith('# q_fail'):
        qf = [float(x) for x in l.split()[2:4]]
    elif l[0].isdigit():
        v = l.split(','); R.append([int(v[0]), ff(v[1]), ff(v[2]), ff(v[3]), ff(v[4]), int(v[5])])
R = np.array(R)
print('q_fail', qf)
for G in (1, 2, 3, 4):
    g = R[R[:, 0] == G]
    if not len(g): print('grid', G, 'absent'); continue
    ev = g[g[:, 5] == 0]
    codes = {int(c): int((g[:, 5] == c).sum()) for c in np.unique(g[:, 5])}
    m = np.max(np.abs(ev[:, 3:5]), axis=1); i = np.argmin(m)
    p1 = np.unique(g[:, 1]); p2 = np.unique(g[:, 2])
    # along p_L at the p_M column nearest q_fail and at the min point
    jumps = []
    for pm in (p2[np.argmin(abs(p2 - qf[1]))], ev[i, 2]):
        row = ev[ev[:, 2] == pm]; row = row[np.argsort(row[:, 1])]
        d = np.abs(np.diff(row[:, 3]))
        jumps.append((d.max() / max(np.median(d), 1e-300), row[np.argmax(d), 1] / qf[0] - 1, d.max()))
    s1 = np.sign(ev[:, 3]); s2 = np.sign(ev[:, 4])
    print(f'grid {G}: n={len(g)} codes={codes} evaluable pL range rel [{ev[:,1].min()/qf[0]-1:+.2e},{ev[:,1].max()/qf[0]-1:+.2e}]'
          f' min max|r|={m[i]:.3e} at rel ({ev[i,1]/qf[0]-1:+.3e},{ev[i,2]/qf[1]-1:+.3e}); r1 sign +/-: {(s1>0).sum()}/{(s1<0).sum()} r2: {(s2>0).sum()}/{(s2<0).sum()}')
    for k, (ratio, at, dmax) in enumerate(jumps):
        print(f'   r1 jump along pL ({"pM=q_fail" if k==0 else "pM at min"}): max/median={ratio:.1f} at rel pL {at:+.3e} (|dr1|={dmax:.3e})')
