"""Round 24 (P2.6/P2.7/P4.3): lumped-equipment design of SS1 and its sensitivity.

Per run over the window [t0, t1] (established regime; deterministic cycles are NOT independent replicas):
  P_b (riser base) mean/min/max/peak-to-peak, cycle minima (> 40 s apart) and intervals, P_s mean/p-p, inlet gas
  mass flow mean and relative p-p, riser liquid inventory min/max and fraction lost in the blowdown, mean riser void at
  the P_b minima, gravitational part of the P_b excursion (rho g dz of the riser inventory), duration of the
  blowdown (P_b falling from 90 % to 10 % of the cycle drop), separator inventories (equipment.csv) and the
  coupled-balance maximum (run_status).
Main effects and interaction of the 2^2 design A = separator (CONSTANT | DYNAMIC), B = gas feed (CONSTANT | VALVE),
as differences of means; comparison with the experiment (BBN 2010 Table 3 case 2 and digitized Fig. 10) and with the
R23 forced design (doe_bc.json).
usage: r24_doe_equipment.py RUNS_DIR OUT_DIR R23_DOE_JSON FIG10_DIR t0 t1 [LABEL=RUN ...]
"""
import json, os, sys
import numpy as np

runs, out, r23json, fig10, t0, t1 = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], float(sys.argv[5]), float(sys.argv[6])
pairs = [a.split('=', 1) for a in sys.argv[7:]] or [('D1', 'D1_CONST'), ('D2', 'D2_SEP'), ('D3', 'D3_FEED'), ('D4', 'D4_BOTH')]
SIGN = {'D1': (-1, -1), 'D2': (1, -1), 'D3': (-1, 1), 'D4': (1, 1)}
os.makedirs(out, exist_ok=True)


def csv(p):
    with open(p) as f:
        h = f.readline().strip().split(',')
    m = np.genfromtxt(p, delimiter=',', skip_header=1, invalid_raise=False)
    m = np.atleast_2d(m)
    return {k: m[:, i] for i, k in enumerate(h) if i < m.shape[1]}


def minima(t, v, sep=40.0):
    out_ = []
    for i in range(1, len(t) - 1):
        if v[i] < v[i - 1] and v[i] <= v[i + 1]:
            w = (t > t[i] - sep) & (t < t[i] + sep)
            if v[i] == v[w].min():
                out_.append(i)
    return out_


def status(d):
    p = os.path.join(d, 'run_status.txt')
    if not os.path.exists(p):
        return {}
    return {l.split('=', 1)[0]: l.split('=', 1)[1].strip() for l in open(p).read().splitlines() if '=' in l}


res = {'window_s': [t0, t1], 'runs': {}}
series = {}
for lab, r in pairs:
    d = os.path.join(runs, r)
    if not os.path.exists(os.path.join(d, 'monitor.csv')):
        continue
    m = csv(os.path.join(d, 'monitor.csv'))
    t = m['time_s']; w = (t >= t0) & (t <= t1)
    if w.sum() < 100:
        continue
    pb = m['p_riser_base_Pa'] / 1e5; ps = m['p_separator_Pa'] / 1e5
    mg = m.get('mdot_g_in_kg_s', np.full_like(t, np.nan)); mlr = m['Ml_riser_kg']
    im = minima(t[w], pb[w]); tm = t[w][im]
    iv = np.diff(tm)
    # blowdown duration: from the last cycle maximum before each minimum, P_b drop 90 % -> 10 %
    bd = []
    for k in range(1, len(tm)):
        seg = (t >= tm[k - 1]) & (t <= tm[k]); ts, ys = t[seg], pb[seg]
        if len(ts) < 10:
            continue
        j = np.argmax(ys); ymax, ymin = ys[j], ys[-1]
        after = slice(j, len(ys))
        hi = ymin + 0.9 * (ymax - ymin); lo_ = ymin + 0.1 * (ymax - ymin)
        ta = ts[after][np.argmax(ys[after] <= hi)]; tb = ts[after][np.argmax(ys[after] <= lo_)]
        bd.append(float(tb - ta))
    # phase of the boundary responses relative to the P_b minima (experiment, R24 P2.2: Q_g0 maximum 2.5-5.1 s BEFORE,
    # P_s minimum 8.8-13.3 s AFTER each P_b minimum)
    lag_ps, lag_ps_max, lag_mg = [], [], []
    for tt in tm:
        ww = (t > tt - 40) & (t < tt + 40)
        if ww.sum() < 20:
            continue
        if np.ptp(ps[ww]) > 0:
            lag_ps.append(float(t[ww][np.argmin(ps[ww])] - tt)); lag_ps_max.append(float(t[ww][np.argmax(ps[ww])] - tt))
        if np.isfinite(mg[ww]).all() and np.ptp(mg[ww]) > 0:
            lag_mg.append(float(t[ww][np.argmax(mg[ww])] - tt))
    st = status(d)
    rec = {'run': r, 't_end_s': float(t[-1]), 'termination': st.get('termination_reason', 'RUNNING'),
           'lag_Ps_min_after_Pb_min_s': lag_ps, 'lag_Ps_max_after_Pb_min_s': lag_ps_max, 'lag_mg_in_max_after_Pb_min_s': lag_mg,
           'P_b_mean': float(pb[w].mean()), 'P_b_min': float(pb[w].min()), 'P_b_max': float(pb[w].max()), 'P_b_p2p': float(np.ptp(pb[w])),
           'cycles': int(len(iv)), 'period_mean_s': float(iv.mean()) if len(iv) else None, 'period_std_s': float(iv.std()) if len(iv) > 1 else None,
           'intervals_s': iv.round(2).tolist(), 'P_s_mean': float(ps[w].mean()), 'P_s_p2p': float(np.ptp(ps[w])),
           'mg_in_mean': float(np.nanmean(mg[w])), 'mg_in_rel_p2p': float(np.ptp(mg[w]) / np.nanmean(mg[w])) if np.nanmean(mg[w]) > 0 else None,
           'Ml_riser_max_kg': float(mlr[w].max()), 'Ml_riser_min_kg': float(mlr[w].min()),
           'riser_liquid_lost_frac': float(1 - mlr[w].min() / mlr[w].max()), 'blowdown_s': float(np.mean(bd)) if bd else None,
           'balance_max_kg': [st.get('equipment_balance_max_abs_liquid_kg'), st.get('equipment_balance_max_abs_gas_kg')]}
    if 'alpha_riser_mean' in m:
        rec['alpha_riser_at_min'] = float(np.mean(m['alpha_riser_mean'][w][im]))
    eq = os.path.join(d, 'equipment.csv')
    if os.path.exists(eq):
        e = csv(eq); we = (e['time_s'] >= t0) & (e['time_s'] <= t1)
        rec.update({'sep_p_p2p_bar': float(np.ptp(e['p_sep_Pa'][we]) / 1e5), 'sep_Vg_min_m3': float(e['Vg_sep_m3'][we].min()),
                    'sep_Vg_max_m3': float(e['Vg_sep_m3'][we].max()), 'feed_flow_rel_p2p': float(np.ptp(e['mg_feed_to_pipe_kg_s'][we]) / np.mean(e['mg_feed_to_pipe_kg_s'][we])) if e['mg_feed_to_pipe_kg_s'][we].mean() > 0 else None,
                    'coupled_balance_last_kg': [float(e['balance_l_kg'][-1]), float(e['balance_g_kg'][-1])]})
    res['runs'][lab] = rec
    series[lab] = (t, pb, ps, mg, mlr)
    print('%-12s %-18s t_end %7.1f %-10s cycles %2d T %6.2f +- %5.2f  Pb mean %.4f min %.4f p2p %.4f  Ps p2p %.4f  mg p2p %.3f  liq lost %.3f  blowdown %s' % (
        lab, r, rec['t_end_s'], rec['termination'], rec['cycles'], rec['period_mean_s'] or 0, rec['period_std_s'] or 0, rec['P_b_mean'],
        rec['P_b_min'], rec['P_b_p2p'], rec['P_s_p2p'], rec['mg_in_rel_p2p'] or 0, rec['riser_liquid_lost_frac'], rec['blowdown_s']))
    print('             lags after the P_b minimum (median, s): P_s min %s  P_s max %s  inlet gas max %s' % (
        np.median(lag_ps) if lag_ps else None, np.median(lag_ps_max) if lag_ps_max else None, np.median(lag_mg) if lag_mg else None))
keys = ['period_mean_s', 'P_b_mean', 'P_b_min', 'P_b_max', 'P_b_p2p', 'P_s_p2p', 'mg_in_rel_p2p', 'riser_liquid_lost_frac', 'blowdown_s']
if all(k in res['runs'] for k in SIGN):
    eff = {}
    for k in keys:
        y = {c: res['runs'][c][k] for c in SIGN}
        if any(v is None for v in y.values()):
            continue
        eff[k] = {'A_separator': sum(SIGN[c][0] * y[c] for c in SIGN) / 2, 'B_feed': sum(SIGN[c][1] * y[c] for c in SIGN) / 2,
                  'AB': sum(SIGN[c][0] * SIGN[c][1] * y[c] for c in SIGN) / 2}
        print('effect %-24s A(separator) %+.4f  B(feed) %+.4f  AB %+.4f' % (k, eff[k]['A_separator'], eff[k]['B_feed'], eff[k]['AB']))
    res['effects'] = eff
res['experiment'] = {'T_FFT_s': 85.6, 'T_digitized_mean_s': 82.5, 'dP_table_bar': 0.51, 'P_b_p2p_digitized_bar': 0.533,
                     'P_b_min_bar': 2.601, 'P_s_p2p_bar': 0.112, 'mg_in_rel_p2p': (0.348 - 0.201) / 0.246, 'BBN_model_T_s': 80.4, 'BBN_model_dP_bar': 0.22}
if os.path.exists(r23json):
    res['r23_forced'] = {c: {k: v.get(k) for k in ('P_b_min', 'P_b_p2p', 'mean_interval_s')} for c, v in json.load(open(r23json))['runs'].items()}
json.dump(res, open(os.path.join(out, 'doe_equipment.json'), 'w'), indent=1)
try:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    cols = ['#2a6fdb', '#d9622b', '#1f9e74', '#8b5cc7', '#b8860b', '#555555', '#c71585', '#20b2aa', '#8b4513', '#4682b4', '#9acd32']
    fig, ax = plt.subplots(3, 1, figsize=(11, 8.5), sharex=True)
    for k, (lab, (t, pb, ps, mg, mlr)) in enumerate(series.items()):
        w = (t >= t1 - 300) & (t <= t1)
        ax[0].plot(t[w], pb[w], color=cols[k % len(cols)], lw=1.0, label=lab)
        ax[1].plot(t[w], ps[w], color=cols[k % len(cols)], lw=1.0)
        ax[2].plot(t[w], mlr[w], color=cols[k % len(cols)], lw=1.0)
    ax[0].axhline(2.601, color='k', ls='--', lw=0.8); ax[0].text(t1 - 300, 2.605, 'experimental P_b min 2.60 bar', fontsize=7)
    ax[0].set_ylabel('P_b (bar abs)'); ax[1].set_ylabel('P_s (bar abs)'); ax[2].set_ylabel('riser liquid (kg)'); ax[2].set_xlabel('time (s)')
    ax[0].legend(fontsize=7, ncol=4, loc='lower left')
    for a in ax:
        a.grid(alpha=0.3)
    fig.suptitle('SS1, Euler N51, Burr isothermal EOS: lumped separator / gas feed (synthetic parameters, exploratory)', fontsize=9)
    fig.tight_layout(); fig.savefig(os.path.join(out, 'doe_equipment.png'), dpi=130)
except Exception as exc:
    print('figure skipped', exc)
