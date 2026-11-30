"""R25 P2.5/P2.6: metrics of the incremental equipment investigation (E1-E7) and the sensitivities.

Per run over [t0, t1]: period (minima of P_b more than 40 s apart, mean interval and dispersion), peak-to-peak and mean
minimum of P_b, separator pressure P_s = p_separator of the monitor (S104 for CRANFIELD) p-p, lag of the P_s maximum and
minimum relative to each P_b minimum (median, s; negative = before the minimum), S101 pressure p-p, S104 level range,
valve ranges, fraction of steps with gas-line reversal, riser liquid fraction lost in the blowdown, inlet gas p-p.
Experiment (BBN 2010 case 2 + digitized Fig. 10, R23/R24): T 85.6 s, dP_b 0.51 bar, P_b min 2.601 bar, P_s p-p 0.112 bar,
P_s max -8..-12 s, P_s min +9..+13 s; BBN model 80.4 s, 0.22 bar.
usage: r25_doe.py OUT_JSON t0 t1 LABEL=RUN_DIR ...
"""
import json, sys
import numpy as np

out, t0, t1 = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
pairs = [a.split('=', 1) for a in sys.argv[4:]]


def csv(p):
    with open(p) as f:
        h = f.readline().strip().split(',')
    m = np.atleast_2d(np.genfromtxt(p, delimiter=',', skip_header=1, invalid_raise=False))
    return {k: m[:, i] for i, k in enumerate(h) if i < m.shape[1]}


def minima(t, v, sep=40.0):
    idx = []
    for i in np.argsort(v):
        if all(abs(t[i] - t[j]) > sep for j in idx):
            idx.append(i)
        if len(idx) > 60:
            break
    idx = sorted(i for i in idx if v[i] < np.percentile(v, 25) and t[0] + 5.0 < t[i] < t[-1] - 5.0)
    return idx


res = {}
for lab, d in pairs:
    r = {'run': d.split('/')[-1]}
    try:
        st = dict(l.split('=', 1) for l in open(d + '/run_status.txt').read().splitlines() if '=' in l)
        r['termination'] = st.get('termination_reason', '?').strip(); r['reached_s'] = float(st.get('reached_time_s', 'nan'))
    except OSError:
        r['termination'] = 'NO_STATUS'
    m = csv(d + '/monitor.csv'); t = m['time_s']; w = (t >= t0) & (t <= t1)
    t, pb, ps = t[w], m['p_riser_base_Pa'][w] / 1e5, m['p_separator_Pa'][w] / 1e5
    if len(t) < 10:
        res[lab] = r; continue
    mi = minima(t, pb)
    tm = t[mi]; dtm = np.diff(tm)
    r.update({'cycles': int(len(dtm)), 'T_s': float(np.mean(dtm)) if len(dtm) else None, 'T_sd_s': float(np.std(dtm)) if len(dtm) > 1 else None,
              'Pb_p2p_bar': float(pb.max() - pb.min()), 'Pb_min_bar': float(np.mean(pb[mi])), 'Pb_max_bar': float(pb.max()),
              'Ps_mean_bar': float(ps.mean()), 'Ps_p2p_bar': float(ps.max() - ps.min())})
    lmax, lmin = [], []
    for k in range(len(mi) - 1):
        a, b = tm[k], tm[k + 1]
        # P_s extrema in the half-cycle window around each P_b minimum
        sel = (t >= a - 0.5 * (b - a)) & (t <= a + 0.5 * (b - a))
        if sel.sum() > 5:
            lmax.append(float(t[sel][np.argmax(ps[sel])] - a)); lmin.append(float(t[sel][np.argmin(ps[sel])] - a))
    r['Ps_max_lag_s'] = float(np.median(lmax)) if lmax else None
    r['Ps_min_lag_s'] = float(np.median(lmin)) if lmin else None
    ml = m['Ml_riser_kg'][w]
    if len(mi) > 1:
        lost = [(ml[(t >= tm[k]-40) & (t <= tm[k])].max() - ml[(t >= tm[k]) & (t <= tm[k]+20)].min()) / ml[(t >= tm[k]-40) & (t <= tm[k])].max() for k in range(1, len(mi))]
        r['riser_liquid_lost'] = float(np.median(lost))
    gin = m['mdot_g_in_kg_s'][w]; r['gas_in_rel_p2p'] = float((gin.max() - gin.min()) / max(abs(gin.mean()), 1e-30))
    try:
        c = csv(d + '/cranfield.csv'); tc = c['time_s']; wc = (tc >= t0) & (tc <= t1)
        r.update({'p_S101_p2p_bar': float(np.ptp(c['p_S101_Pa'][wc]) / 1e5), 'p_S101_mean_bar': float(c['p_S101_Pa'][wc].mean() / 1e5),
                  'z_S104_range_m': [float(c['z_S104_m'][wc].min()), float(c['z_S104_m'][wc].max())],
                  'yL_range': [float(c['yL'][wc].min()), float(c['yL'][wc].max())], 'yP_range': [float(c['yP'][wc].min()), float(c['yP'][wc].max())],
                  'gasline_reversed_frac': float(np.mean(c['mg_line_kg_s'][wc] < 0)),
                  'level_valve_saturated_frac': float(np.mean((c['uL'][wc] == 0) | (c['uL'][wc] == 1))),
                  'vent_saturated_frac': float(np.mean((c['uP'][wc] == 0) | (c['uP'][wc] == 1))),
                  'mg_line_max_kg_s': float(c['mg_line_kg_s'][wc].max()), 'mg_vent_range': [float(c['mg_vent_kg_s'][wc].min()), float(c['mg_vent_kg_s'][wc].max())]})
    except (OSError, KeyError):
        pass
    try:
        e = csv(d + '/equipment.csv'); r['balance_max_kg'] = [float(np.abs(e['balance_l_kg']).max()), float(np.abs(e['balance_g_kg']).max())]
    except (OSError, KeyError):
        pass
    res[lab] = r
res['_experiment'] = {'T_s': 85.6, 'Pb_p2p_bar': 0.51, 'Pb_min_bar': 2.601, 'Ps_p2p_bar': 0.112, 'Ps_max_lag_s': '-8..-12', 'Ps_min_lag_s': '+9..+13',
                      'BBN_model': {'T_s': 80.4, 'Pb_p2p_bar': 0.22}}
json.dump(res, open(out, 'w'), indent=1)
print('%-10s %-9s %3s %7s %6s %7s %7s %7s %6s %6s %7s %6s %s' % ('case', 'term', 'cyc', 'T', 'sd', 'dPb', 'Pbmin', 'Ps_pp', 'lagMx', 'lagMn', 'p1_pp', 'lost', 'rev/satL/satP'))
for lab, r in res.items():
    if lab.startswith('_'):
        continue
    f = lambda k, fm='%7.3f': (fm % r[k]) if isinstance(r.get(k), (int, float)) else '   -   '
    print('%-10s %-9s %3s %s %s %s %s %s %s %s %s %s %s' % (lab, str(r.get('termination', ''))[:9], r.get('cycles', '-'), f('T_s', '%7.2f'), f('T_sd_s', '%6.2f'),
          f('Pb_p2p_bar'), f('Pb_min_bar'), f('Ps_p2p_bar'), f('Ps_max_lag_s', '%6.1f'), f('Ps_min_lag_s', '%6.1f'), f('p_S101_p2p_bar'),
          f('riser_liquid_lost', '%6.3f'), '%s/%s/%s' % (r.get('gasline_reversed_frac', '-'), r.get('level_valve_saturated_frac', '-'), r.get('vent_saturated_frac', '-'))))
