#!/usr/bin/env python3
"""R26 P3/P4.3: per-cycle SS1 metrics with the R19 delimitation and tolerances (seal = front.csv event 1; stages;
established = |dT| <= 0.5 %, |d dPb| <= 0.5 %, |dx_max| <= 1 %), reading .csv or .csv.gz (r26_io).
Metrics per cycle: period, riser-base pressure min/max/amplitude, inlet pressure amplitude, x_max, riser liquid
inventory max/min and fraction lost, peak outlet gas and liquid mass flows, liquid mass expelled above the mean
inflow, stage durations (formation, production, penetration, blowdown).
Summary over the cycles after T_SKIP: mean, std (ddof 1), n; R19 established count at the end.
usage: r26_conv.py OUT.json T_SKIP LABEL=RUN_DIR [...]"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from r26_io import read_table

TOL = dict(period=5e-3, amplitude=5e-3, x_max=1e-2, n=5)


def col(d, name, cols):
    h, a = read_table(d, name)
    return [a[:, h.index(c)] for c in cols]


def analyse(d, tskip):
    t, ev, x = col(d, 'front.csv', ['time_s', 'event', 'front_position_m'])
    seal = t[ev == 1]; pen = t[ev == 4]
    tc, mlr, mgo, mlo, mli = col(d, 'conservation.csv', ['time_s', 'Ml_riser_kg', 'mdot_g_out_kg_s', 'mdot_l_out_kg_s', 'mdot_l_in_kg_s'])
    tm, pb, pin = col(d, 'monitor.csv', ['time_s', 'p_riser_base_Pa', 'p_in_Pa'])
    ho = []
    if os.path.exists(os.path.join(d, 'riser_front.csv')) or os.path.exists(os.path.join(d, 'riser_front.csv.gz')):
        th, hc = col(d, 'riser_front.csv', ['time_s', 'head_cell_from_junction'])
        ho = [th[i] for i in range(1, len(th)) if hc[i] == 0 and hc[i - 1] > 0]
    cyc = []
    for a, b in zip(seal[:-1], seal[1:]):
        m = (tm >= a) & (tm < b); mc = (tc >= a) & (tc < b); mf = (t >= a) & (t < b)
        if m.sum() < 3 or mc.sum() < 3: continue
        seg = mlr[mc]; tt = tc[mc]; lo, hi = seg.min(), seg.max()
        jf = np.argmax(seg >= lo + 0.995 * (hi - lo)); t_full = tt[jf]
        v = pen[(pen > a) & (pen < b)]; h = [q for q in ho if len(v) and v[0] < q < b]
        qin = np.trapz(mli[mc], tt) / (tt[-1] - tt[0]) if tt[-1] > tt[0] else np.nan
        exc = np.trapz(np.maximum(mlo[mc] - qin, 0.0), tt)
        c = dict(t_seal=float(a), T=float(b - a), pb_min=float(pb[m].min() / 1e5), pb_max=float(pb[m].max() / 1e5),
                 A=float((pb[m].max() - pb[m].min()) / 1e5), A_in=float((pin[m].max() - pin[m].min()) / 1e5),
                 x_max=float(x[mf].max()) if mf.any() else None, Ml_riser_max=float(hi), Ml_riser_min=float(lo),
                 riser_lost=float((hi - lo) / hi), mg_out_max=float(mgo[mc].max()), ml_out_max=float(mlo[mc].max()),
                 liquid_expelled_kg=float(exc))
        if len(v):
            c['st_formation'] = float(t_full - a); c['st_production'] = float(v[0] - t_full)
            if h:
                c['st_penetration'] = float(h[0] - v[0]); c['st_blowdown'] = float(b - h[0])
            else:
                c['st_penetration_blowdown'] = float(b - v[0])
        cyc.append(c)
    for k, c in enumerate(cyc):
        p = cyc[k - 1] if k else None
        c['established'] = bool(p and abs(c['T'] - p['T']) <= TOL['period'] * c['T'] and abs(c['A'] - p['A']) <= TOL['amplitude'] * c['A']
                                and c['x_max'] is not None and p['x_max'] is not None and abs(c['x_max'] - p['x_max']) <= TOL['x_max'] * max(c['x_max'], 1e-9))
    nest = 0
    for c in reversed(cyc):
        if c['established']: nest += 1
        else: break
    sel = [c for c in cyc if c['t_seal'] > tskip]
    summ = {}
    for k in ('T', 'A', 'A_in', 'pb_min', 'pb_max', 'x_max', 'riser_lost', 'mg_out_max', 'ml_out_max', 'liquid_expelled_kg',
              'st_formation', 'st_production', 'st_penetration', 'st_blowdown', 'st_penetration_blowdown', 'Ml_riser_max'):
        v = [c[k] for c in sel if c.get(k) is not None]
        if v: summ[k] = dict(mean=float(np.mean(v)), std=float(np.std(v, ddof=1)) if len(v) > 1 else None, n=len(v))
    st = {}
    p = os.path.join(d, 'run_status.txt')
    if os.path.exists(p):
        for l in open(p, errors='replace'):
            if '=' in l: k, v = l.strip().split('=', 1); st[k] = v.strip()
    return dict(run=d, termination=st.get('termination_reason', 'RUNNING'), t_end=float(tm[-1]), n_cycles=len(cyc),
                n_after_skip=len(sel), established_at_end=nest, r19_qualified=nest >= TOL['n'], summary=summ, cycles=cyc)


if __name__ == '__main__':
    out, tskip = sys.argv[1], float(sys.argv[2]); res = {}
    for a in sys.argv[3:]:
        lab, d = a.split('=', 1)
        try:
            res[lab] = analyse(d, tskip)
        except Exception as e:  # noqa
            res[lab] = dict(run=d, error=repr(e)); print(f"{lab:22s} ERROR {e!r}"); continue
        s = res[lab]['summary']; g = lambda k: s.get(k, {}).get('mean', float('nan'))
        sd = s.get('T', {}).get('std') or float('nan')
        print(f"{lab:22s} {res[lab]['termination'][:10]:10s} t {res[lab]['t_end']:6.0f} cyc {res[lab]['n_cycles']:2d}/{res[lab]['n_after_skip']:2d} est {res[lab]['established_at_end']:2d} "
              f"T {g('T'):7.3f}±{sd:.3f} A {g('A'):.4f} Pbmin {g('pb_min'):.4f} x {g('x_max'):.3f} lost {g('riser_lost'):.3f}")
    json.dump(res, open(out, 'w'), indent=1, default=float)
