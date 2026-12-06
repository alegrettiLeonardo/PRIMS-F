#!/usr/bin/env python3
"""R27.8 P4.4 secondary diagnostic: slug length by the definition of Balino, Burr & Nemoto (2010, p. 656).

BBN: "the slug length can be calculated by integrating the liquid superficial velocity at the top of the riser in the
period in which the void fraction is zero". The FROZEN classifier r277_classify5.py (CRIT sha256 49f92667...)
integrates j_l at the top over the period in which the gas passage at the riser BASE is blocked. The two windows
differ: the BBN window also contains the bubble-penetration phase (gas already past the base, slug still leaving the
top) and excludes any blocked time in which the liquid column has not yet reached the top.

This script does NOT change the classifier or its decision. It reuses the classifier's own cycle segmentation
(r277_classify5.analyse, imported unchanged) and reports, per cycle and per run, L_s^BBN(eps) = integral over the
cycle of j_l,out * [alpha_out <= eps] dt next to the classifier's L_s.

Pre-registered (2026-12-03, written before this script was run on any case): main eps = 1e-3 (top-cell void
fraction "zero" to three decimals); sensitivity eps = 1e-4 and 1e-2. Ratio r = L_s / s_t, s_t = CRIT['s_t_m'].

usage: r278_ls_bbn.py OUT.csv RUN_DIR [RUN_DIR ...]
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'r277', 'tools'))
import r277_classify5 as C  # noqa: E402

EPS = (1e-3, 1e-4, 1e-2)


def run(d):
    h, m = C.table(d, 'monitor.csv')
    c = {k: i for i, k in enumerate(h)}
    t = m[:, c['time_s']]
    feat, cyc = C.analyse(t, m, c)
    a = m[:, c['alpha_out']]; j = m[:, c['jl_out_m_s']]
    rows = []
    for k, y in enumerate(cyc):
        s = (t >= y['t0']) & (t <= y['t0'] + y['T'])
        row = dict(run=os.path.basename(d.rstrip('/')), cycle=k, t0=y['t0'], T=y['T'], blocked=y['blocked'],
                   L_s_classifier=y['L_s'])
        for e in EPS:
            top = a[s] <= e
            row['L_s_bbn_%g' % e] = float(np.trapz(np.where(top, j[s], 0.0), t[s]))
            row['t_top_liquid_%g' % e] = float(np.trapz(top.astype(float), t[s]))
        rows.append(row)
    return rows


def main():
    out = sys.argv[1]; allr = []
    st = C.CRIT['s_t_m']
    for d in sys.argv[2:]:
        rows = run(d); allr += rows
        if not rows:
            print('%-22s no cycles' % os.path.basename(d.rstrip('/'))); continue
        # same tail as the classifier decision: the last n_sig cycles
        tail = rows[-C.CRIT['n_sig']:]
        lc = np.array([r['L_s_classifier'] for r in tail])
        msg = '%-22s ncyc %2d  r_classifier %.4f (min %.4f max %.4f)' % (
            rows[0]['run'], len(rows), lc.mean() / st, lc.min() / st, lc.max() / st)
        for e in EPS:
            lb = np.array([r['L_s_bbn_%g' % e] for r in tail])
            msg += '  r_BBN(%g) %.4f (min %.4f max %.4f)' % (e, lb.mean() / st, lb.min() / st, lb.max() / st)
        print(msg)
    if allr:
        keys = list(allr[0].keys())
        with open(out, 'w') as f:
            f.write(','.join(keys) + '\n')
            for r in allr:
                f.write(','.join(str(r[k]) for k in keys) + '\n')


if __name__ == '__main__':
    main()
