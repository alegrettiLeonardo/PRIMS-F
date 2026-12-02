#!/usr/bin/env python3
"""R27.6: hyperbolicity of the stratified closure as a function of the liquid-film Reynolds number (DIAGNOSTIC).

For alpha in a grid and Re_l in a grid (both signs of u_l), u_l follows from Re_l, u_g is every root of R = 0
(scan), at the pressure of the cell. Prints, per Re_l, the number of states and of non-hyperbolic states (Delta <= 0),
and whether IKH / X_TD classify them as stratified. usage: r276_band_scan.py RUN_DIR CELL OUT_TSV [--p=P]"""
import sys
import os
import mpmath as mp
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import r276_stratified_hyperbolicity as h  # noqa: E402

mp.mp.dps = 30
run_dir, cell, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
m, t, dt, rows = h.load(run_dir)
th = rows[cell]['theta']
p = m.recover(rows[cell]['old'], th)[0][1]
for a in sys.argv[4:]:
    if a.startswith('--p='):
        p = mp.mpf(a[4:])
res = ['1000', '1900', '1990', '2001', '2050', '2100', '2150', '2199', '2201', '2250', '2290', '2310', '3000']
alphas = [mp.mpf(k) / 20 for k in range(2, 20)]
ugs = [mp.mpf(k) / 2 for k in range(-240, 81)]
with open(out, 'w') as f:
    f.write('# p=%s cell %d of %s\n' % (h.fmt(p), cell, run_dir))
    f.write('Re_l\tsign_ul\talpha\tul\tug\tdisc\tlam1\tlam2\tlam3\tIKH\tX_TD\tVKH\n')
    for rtxt in res:
        for sg in (1, -1):
            tot = bad = bad_strat = 0
            for a in alphas:
                gm, gi, dl, dg = m.geom(a)
                rl = m.rho_l(p) * m.wr
                ul = sg * mp.mpf(rtxt) * m.mul / (rl * dl) / m.wu
                G = lambda ug: m.R([a, p, ul, ug], th)
                prev = G(ugs[0])
                for k in range(1, len(ugs)):
                    cur = G(ugs[k])
                    if prev * cur < 0:
                        ug = mp.findroot(G, (ugs[k - 1], ugs[k]), solver='anderson')
                        W = [a, p, ul, ug]
                        cp = m.charpoly(W, th)
                        st = m.stability(W, th)
                        tot += 1
                        if cp['disc'] <= 0:
                            bad += 1
                            if st['dinv'] > 0 and st['xtd'] < 1:
                                bad_strat += 1
                        f.write('\t'.join(h.fmt(x) for x in [mp.mpf(rtxt), sg, a, ul, ug, cp['disc'], *cp['roots'],
                                                             st['dinv'], st['xtd'], st['vkh']]) + '\n')
                    prev = cur
            print('Re_l=%5s sign(u_l)=%+d states=%4d non-hyperbolic=%4d (of which IKH>0 and X_TD<1: %d)' % (
                rtxt, sg, tot, bad, bad_strat))
            f.flush()
