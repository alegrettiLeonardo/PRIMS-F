"""Round 23 (P3.3): 2^2 design of the experimental boundary forcing of SS1 (Balino, Burr & Nemoto 2010, Fig. 10).

Factors: A = inlet gas mass flow (constant deck value | digitized Q_g0 table, mean preserved),
         B = separator pressure (constant 2.08 bar | digitized P_s table, mean preserved).
C1 = (-,-), C2 = (+,-), C3 = (-,+), C4 = (+,+); all restarted from the same state of the reference run.

Per run, over the common window [t0, t1] (tables aligned so that the first experimental minimum of P_b falls on a
minimum of the simulated cycle):
  - P_b mean, min, max, peak-to-peak; cycle minima (local minima separated by > 40 s) and their intervals;
  - comparison with the digitized experimental P_b at the experimental abscissae (no resampling of the
    experiment): RMS difference, mean difference, correlation coefficient; the same for P_s and the inlet
    gas flow actually imposed (boundary check);
  - effects of the design (main effects and interaction, as differences of means of the 2^2 points) for each metric.
Exploratory: one realisation, one phase choice, no cycle-to-cycle statistics of the forcing.

usage: r23_doe_bc.py RUNS_DIR FIG10_DIR TABLES_DIR OUT_DIR [t0 t1]
"""
import json, os, sys
import numpy as np

RUNS = {'C1': 'DOE_C1_CONST', 'C2': 'DOE_C2_GAS', 'C3': 'DOE_C3_PS', 'C4': 'DOE_C4_GAS_PS'}
SIGN = {'C1': (-1, -1), 'C2': (1, -1), 'C3': (-1, 1), 'C4': (1, 1)}


def load_monitor(d):
    with open(os.path.join(d, 'monitor.csv')) as f:
        h = f.readline().strip().split(',')
    m = np.genfromtxt(os.path.join(d, 'monitor.csv'), delimiter=',', skip_header=1)
    return {k: m[:, i] for i, k in enumerate(h)}


def minima(t, v, sep=60.0):
    out = []
    for i in range(1, len(t) - 1):
        if v[i] < v[i - 1] and v[i] <= v[i + 1]:
            w = (t > t[i] - sep / 2) & (t < t[i] + sep / 2)
            if v[i] == v[w].min():
                out.append(i)
    return out


def main():
    runs, fig, tabs, out = sys.argv[1:5]
    os.makedirs(out, exist_ok=True)
    meta = json.load(open(os.path.join(tabs, 'tables.json')))
    texp0, tsim0 = meta['texp_first_minimum_s'], meta['tsim_aligned_minimum_s']
    ex = {k: np.loadtxt(os.path.join(fig, 'bbn2010_fig10_%s.csv' % k), delimiter=',', skiprows=1) for k in ('P_b_bar', 'P_s_bar', 'Q_g0_L_s')}
    for k in ex:
        ex[k][:, 0] = ex[k][:, 0] - texp0 + tsim0
    t0 = float(sys.argv[5]) if len(sys.argv) > 5 else 420.0
    t1 = float(sys.argv[6]) if len(sys.argv) > 6 else 700.0
    res = {'window_s': [t0, t1], 'alignment': {'texp_first_minimum_s': texp0, 'tsim_aligned_minimum_s': tsim0}, 'runs': {}}
    e = ex['P_b_bar']; we = (e[:, 0] >= t0) & (e[:, 0] <= t1)
    ie = minima(e[we, 0], e[we, 1])
    res['experiment'] = {'P_b_mean': float(e[we, 1].mean()), 'P_b_min': float(e[we, 1].min()), 'P_b_max': float(e[we, 1].max()),
                         'P_b_p2p': float(np.ptp(e[we, 1])), 'minima_t_s': [float(e[we, 0][i]) for i in ie],
                         'minima_bar': [float(e[we, 1][i]) for i in ie], 'intervals_s': np.diff([e[we, 0][i] for i in ie]).tolist()}
    series = {}
    for c, r in RUNS.items():
        d = os.path.join(runs, r)
        if not os.path.exists(os.path.join(d, 'monitor.csv')):
            continue
        m = load_monitor(d)
        t = m['time_s']; pb = m['p_riser_base_Pa'] / 1e5; ps = m['p_separator_Pa'] / 1e5; mg = m['mdot_g_in_kg_s']
        w = (t >= t0) & (t <= t1)
        if w.sum() < 10:
            continue
        im = minima(t[w], pb[w])
        tm = [float(t[w][i]) for i in im]
        pbi = np.interp(e[we, 0], t, pb)
        dlt = pbi - e[we, 1]
        s = ex['P_s_bar']; ws = (s[:, 0] >= t0) & (s[:, 0] <= t1)
        q = ex['Q_g0_L_s']; wq = (q[:, 0] >= t0) & (q[:, 0] <= t1)
        st = open(os.path.join(d, 'run_status.txt')).read() if os.path.exists(os.path.join(d, 'run_status.txt')) else ''
        term = [l.split('=', 1)[1] for l in st.splitlines() if l.startswith('termination_reason=')]
        res['runs'][c] = {'run': r, 't_end_s': float(t[-1]), 'termination': term[0] if term else 'RUNNING',
                          'P_b_mean': float(pb[w].mean()), 'P_b_min': float(pb[w].min()), 'P_b_max': float(pb[w].max()),
                          'P_b_p2p': float(np.ptp(pb[w])), 'minima_t_s': tm, 'minima_bar': [float(pb[w][i]) for i in im],
                          'intervals_s': np.diff(tm).tolist(), 'mean_interval_s': float(np.mean(np.diff(tm))) if len(tm) > 1 else None,
                          'P_b_rms_diff_bar': float(np.sqrt(np.mean(dlt ** 2))), 'P_b_mean_diff_bar': float(dlt.mean()),
                          'P_b_corr': float(np.corrcoef(pbi, e[we, 1])[0, 1]),
                          'P_s_rms_diff_bar': float(np.sqrt(np.mean((np.interp(s[ws, 0], t, ps) - s[ws, 1]) ** 2))),
                          'P_s_p2p': float(np.ptp(ps[w])),
                          'mdot_g_in_rel_p2p': float(np.ptp(mg[w]) / np.mean(mg[w])) if np.mean(mg[w]) > 0 else None}
        series[c] = (t, pb, ps, mg)
    keys = ['P_b_mean', 'P_b_min', 'P_b_max', 'P_b_p2p', 'mean_interval_s', 'P_b_rms_diff_bar', 'P_b_corr']
    if len(res['runs']) == 4:
        eff = {}
        for k in keys:
            y = {c: res['runs'][c][k] for c in RUNS}
            if any(v is None for v in y.values()):
                continue
            A = sum(SIGN[c][0] * y[c] for c in RUNS) / 2; B = sum(SIGN[c][1] * y[c] for c in RUNS) / 2
            AB = sum(SIGN[c][0] * SIGN[c][1] * y[c] for c in RUNS) / 2
            eff[k] = {'A_gas': A, 'B_ps': B, 'AB': AB}
        res['effects'] = eff
    json.dump(res, open(os.path.join(out, 'doe_bc.json'), 'w'), indent=1)
    print('experiment  mean %.4f min %.4f max %.4f p2p %.4f intervals %s' % (res['experiment']['P_b_mean'], res['experiment']['P_b_min'],
          res['experiment']['P_b_max'], res['experiment']['P_b_p2p'], np.round(res['experiment']['intervals_s'], 1)))
    for c, v in res['runs'].items():
        print('%s %-14s t_end %.1f %-10s mean %.4f min %.4f max %.4f p2p %.4f T %s rms %.4f corr %.3f Ps_rms %.4f mg_p2p %.3f' % (
            c, v['run'], v['t_end_s'], v['termination'], v['P_b_mean'], v['P_b_min'], v['P_b_max'], v['P_b_p2p'],
            np.round(v['intervals_s'], 2), v['P_b_rms_diff_bar'], v['P_b_corr'], v['P_s_rms_diff_bar'], v['mdot_g_in_rel_p2p'] or 0))
    for k, v in res.get('effects', {}).items():
        print('effect %-18s A(gas) %+.4f  B(Ps) %+.4f  AB %+.4f' % (k, v['A_gas'], v['B_ps'], v['AB']))
    try:
        import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
        fig_, ax = plt.subplots(2, 1, figsize=(10, 6.5), sharex=True)
        ax[0].plot(e[:, 0], e[:, 1], color='k', lw=1.2, label='experiment (BBN 2010 Fig. 10, digitized)')
        cols = {'C1': '#1f77b4', 'C2': '#d62728', 'C3': '#2ca02c', 'C4': '#9467bd'}
        for c, (t, pb, ps, mg) in series.items():
            w = (t >= t0 - 10) & (t <= t1)
            ax[0].plot(t[w], pb[w], color=cols[c], lw=1.0, label='%s %s' % (c, RUNS[c]))
            ax[1].plot(t[w], ps[w], color=cols[c], lw=1.0)
        ax[1].plot(ex['P_s_bar'][:, 0], ex['P_s_bar'][:, 1], color='k', lw=1.0)
        ax[0].set_ylabel('P_b (bar abs)'); ax[1].set_ylabel('P_s (bar abs)'); ax[1].set_xlabel('simulation time (s)')
        ax[0].legend(fontsize=7, loc='lower left', ncol=2); ax[0].set_xlim(t0 - 10, t1)
        for a in ax:
            a.grid(alpha=0.3)
        fig_.suptitle('SS1, Euler N51, isothermal EOS: experimental boundary forcing (2^2 design, exploratory)', fontsize=9)
        fig_.tight_layout(); fig_.savefig(os.path.join(out, 'doe_bc_pb_ps.png'), dpi=130)
    except Exception as exc:
        print('figure skipped:', exc)


main()
