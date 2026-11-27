"""Round 24 (P0.2, P1.5): BDF2 with bdf2_remap_history='RESTART' -- events, history restarts and conservation.

Per run (window t >= t0): steps and time integrated by BDF2 / backward Euler and why (bdf2_steps.csv), events of the
tracked pipe front (formation 1, crossing up 2 / down 3 = conservative remaps, vanishing 4; front.csv) and of the riser
gas head (creation 1, crossings 2/3 = remaps, exit 5 = outlet remap, dissolution 6; riser_front.csv), per cycle
(P_b minima > 40 s apart); global balance of the accepted steps by event type (global_balance.csv: residual of the
converged step per phase and momentum, bookkeeping = remap transfer), Rankine-Hugoniot residual of the front at its
event steps. usage: r24_bdf2_events.py OUT.json t0 RUN_DIR [RUN_DIR ...]
"""
import json, os, sys
import numpy as np


def csv(p):
    with open(p) as f:
        h = f.readline().strip().split(',')
    m = np.atleast_2d(np.genfromtxt(p, delimiter=',', skip_header=1, invalid_raise=False, dtype=None, encoding=None))
    return h, m


def num(p, cols=None):
    with open(p) as f:
        h = f.readline().strip().split(',')
    d = np.atleast_2d(np.genfromtxt(p, delimiter=',', skip_header=1, invalid_raise=False))
    return {k: d[:, i] for i, k in enumerate(h) if i < d.shape[1]}


def minima(t, v, sep=40.0):
    o = []
    for i in range(1, len(t) - 1):
        if v[i] < v[i - 1] and v[i] <= v[i + 1]:
            w = (t > t[i] - sep) & (t < t[i] + sep)
            if v[i] == v[w].min():
                o.append(i)
    return o


out, t0 = sys.argv[1], float(sys.argv[2])
res = {}
for d in sys.argv[3:]:
    name = os.path.basename(d.rstrip('/'))
    r = {}
    if not os.path.exists(os.path.join(d, 'bdf2_steps.csv')):
        continue
    with open(os.path.join(d, 'bdf2_steps.csv')) as f:
        f.readline(); rows = [l.strip().split(',') for l in f if l.strip()]
    t = np.array([float(x[1]) for x in rows]); dt = np.array([float(x[2]) for x in rows]); meth = [x[3].strip() for x in rows]; why = [x[4].strip() for x in rows]
    w = t >= t0
    if not w.any():
        w = t >= 0.0                      # short fixture (e.g. 130 s): whole run
    be = np.array([m_ == 'BE' for m_ in meth])
    r['steps'] = int(w.sum()); r['be_steps_frac'] = float(be[w].mean()); r['be_time_frac'] = float(dt[w & be].sum() / dt[w].sum())
    r['be_reasons'] = {k: int(sum(1 for i in np.where(w & be)[0] if why[i] == k)) for k in sorted(set(why[i] for i in np.where(w & be)[0]))}
    r['dt_mean_s'] = float(dt[w].mean())
    m = num(os.path.join(d, 'monitor.csv')); tm = m['time_s']; wm = tm >= t0
    im = minima(tm[wm], m['p_riser_base_Pa'][wm]); ncyc = max(len(im) - 1, 1)
    r['cycles'] = len(im) - 1; r['period_s'] = float(np.mean(np.diff(tm[wm][im]))) if len(im) > 1 else None
    for k, v in r['be_reasons'].items():
        r['be_%s_per_cycle' % k] = v / ncyc
    ev = {}
    if os.path.exists(os.path.join(d, 'front.csv')):
        f_ = num(os.path.join(d, 'front.csv')); wf = f_['time_s'] >= t0
        for code, lab in ((1, 'front_formation'), (2, 'front_cross_up'), (3, 'front_cross_down'), (4, 'front_vanish')):
            sel = wf & (f_['event'] == code)
            ev[lab] = {'per_cycle': float(sel.sum() / ncyc), 'count': int(sel.sum())}
            if code in (2, 3) and sel.any():
                ev[lab]['remap_liquid_max'] = float(np.abs(f_['remap_liquid'][sel]).max())
            rh = np.abs(np.vstack([f_['rh_liquid_kg_m2_s'][sel], f_['rh_gas_kg_m2_s'][sel]])) if sel.any() else None
            if rh is not None and rh.size:
                ev[lab]['rh_mass_max_kg_m2_s'] = float(np.nanmax(rh))
    if os.path.exists(os.path.join(d, 'riser_front.csv')):
        h_ = num(os.path.join(d, 'riser_front.csv')); wh = h_['time_s'] >= t0
        for code, lab in ((1, 'head_creation'), (2, 'head_cross_up'), (3, 'head_cross_down'), (5, 'head_exit'), (6, 'head_dissolve')):
            sel = wh & (h_['head_event'] == code)
            ev[lab] = {'per_cycle': float(sel.sum() / ncyc), 'count': int(sel.sum())}
    r['events'] = ev
    gb = os.path.join(d, 'global_balance.csv')
    if os.path.exists(gb):
        g = num(gb); wg = g['time_s'] >= t0
        def stats(sel):
            if not sel.any():
                return None
            return {'n': int(sel.sum()), 'Ml_residual_max_kg': float(np.nanmax(np.abs(g['Ml_residual_kg'][sel]))),
                    'Mg_residual_max_kg': float(np.nanmax(np.abs(g['Mg_residual_kg'][sel]))),
                    'P_residual_rel_max': float(np.nanmax(np.abs(g['P_residual_relative'][sel]))),
                    'Ml_bookkeeping_max_kg': float(np.nanmax(np.abs(g['Ml_bookkeeping_kg'][sel]))),
                    'Mg_bookkeeping_max_kg': float(np.nanmax(np.abs(g['Mg_bookkeeping_kg'][sel])))}
        r['balance'] = {'all': stats(wg), 'no_event': stats(wg & (g['front_event'] == 0) & (g['head_event'] == 0))}
        for code, lab in ((1, 'front_formation'), (2, 'front_cross_up'), (3, 'front_cross_down'), (4, 'front_vanish')):
            r['balance'][lab] = stats(wg & (g['front_event'] == code))
        for code, lab in ((1, 'head_creation'), (2, 'head_cross_up'), (3, 'head_cross_down'), (5, 'head_exit'), (6, 'head_dissolve')):
            r['balance'][lab] = stats(wg & (g['head_event'] == code))
        r['balance']['Ml_residual_cum_end_kg'] = float(g['Ml_residual_cum_kg'][-1]); r['balance']['Mg_residual_cum_end_kg'] = float(g['Mg_residual_cum_kg'][-1])
    res[name] = r
    print('%-22s steps %6d BE steps %.3f time %.3f  reasons %s  cycles %d T %s  events/cycle %s' % (
        name, r['steps'], r['be_steps_frac'], r['be_time_frac'], r['be_reasons'], r['cycles'], r['period_s'] and round(r['period_s'], 2),
        {k: round(v['per_cycle'], 2) for k, v in ev.items() if v['per_cycle'] > 0}))
    if 'balance' in r and r['balance']['all']:
        b = r['balance']['all']
        print('    balance all steps: Ml %.2e Mg %.2e kg, P rel %.2e; event steps max: %s' % (b['Ml_residual_max_kg'], b['Mg_residual_max_kg'], b['P_residual_rel_max'],
              {k: '%.1e/%.1e' % (v['Ml_residual_max_kg'], v['Mg_residual_max_kg']) for k, v in r['balance'].items() if isinstance(v, dict) and v and k not in ('all', 'no_event')}))
json.dump(res, open(out, 'w'), indent=1)
