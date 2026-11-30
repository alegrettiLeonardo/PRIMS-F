"""Round 24 (P2.2): audit of the digitized BBN 2010 Fig. 10 (SS1, data of Wordsworth et al. 1998).

- time span, sampling of the digitized curves (pixel step), and the period estimates: intervals between P_b minima,
  mean cycle from the first to the last minimum, and the FFT peak of the digitized window (with the bin spacing
  1/T_window and the zero-padded peak); the FFT resolution of the full 1500 s record of the paper (bins k/1500 Hz);
- P_b / P_s extremes and amplitudes; P_s and Q_g0 phase relative to the P_b minima (lag of their extrema);
- standard-flow conversion check: rho_std = P_std/(R T_std) and the mean superficial velocity of Q_g0 vs Table 3.
usage: r24_fig10_audit.py FIG10_DIR OUT_JSON
"""
import json, os, sys
import numpy as np

d, out = sys.argv[1], sys.argv[2]
ex = {k: np.loadtxt(os.path.join(d, 'bbn2010_fig10_%s.csv' % k), delimiter=',', skiprows=1) for k in ('P_b_bar', 'P_s_bar', 'Q_g0_L_s')}
res = {}
for k, a in ex.items():
    t = a[:, 0]; dt = np.diff(t)
    res[k] = {'t_first_s': float(t[0]), 't_last_s': float(t[-1]), 'points': int(len(t)), 'dt_median_s': float(np.median(dt)),
              'dt_max_s': float(dt.max()), 'mean': float(a[:, 1].mean()), 'min': float(a[:, 1].min()), 'max': float(a[:, 1].max())}
pb = ex['P_b_bar']; t = pb[:, 0]; y = pb[:, 1]


def minima(t, v, sep=40.0):
    o = []
    for i in range(1, len(t) - 1):
        if v[i] < v[i - 1] and v[i] <= v[i + 1]:
            w = (t > t[i] - sep) & (t < t[i] + sep)
            if v[i] == v[w].min():
                o.append(i)
    return o


im = minima(t, y); tm = t[im]
res['P_b_minima_t_s'] = tm.round(2).tolist(); res['P_b_minima_bar'] = y[im].round(4).tolist()
res['intervals_s'] = np.diff(tm).round(2).tolist()
res['mean_cycle_first_to_last_min_s'] = float((tm[-1] - tm[0]) / (len(tm) - 1)) if len(tm) > 1 else None
# FFT of the uniformly resampled window (linear interpolation on the median step), mean removed
tu = np.arange(t[0], t[-1], np.median(np.diff(t))); yu = np.interp(tu, t, y) - np.interp(tu, t, y).mean()
T = tu[-1] - tu[0]
for pad, lab in ((1, 'fft_window'), (16, 'fft_window_zero_padded_x16')):
    n = len(yu) * pad; f = np.fft.rfftfreq(n, tu[1] - tu[0]); s = np.abs(np.fft.rfft(yu, n))
    k = np.argmax(s[1:]) + 1
    res[lab] = {'peak_period_s': float(1 / f[k]), 'bin_spacing_Hz': float(f[1]), 'window_s': float(T),
                'neighbour_periods_s': [float(1 / f[k + 1]) if k + 1 < len(f) else None, float(1 / f[k - 1]) if k > 1 else None]}
res['full_record_fft_bins_near_85s'] = {('k=%d' % k): round(1500.0 / k, 2) for k in (16, 17, 18, 19)}
# phase of P_s and Q_g0 relative to the P_b minima: time of the P_s minimum / Q_g0 maximum within +-40 s
for k, sgn in (('P_s_bar', -1), ('Q_g0_L_s', 1)):
    a = ex[k]; lags = []
    for tt in tm:
        w = (a[:, 0] > tt - 40) & (a[:, 0] < tt + 40)
        if w.sum() < 5:
            continue
        j = np.argmax(sgn * a[w, 1]); lags.append(float(a[w, 0][j] - tt))
    res[k + '_extremum_lag_after_Pb_min_s'] = lags
rho_std = 101300.0 / (287.0 * 293.15); A = np.pi * 0.05254 ** 2 / 4
res['standard_conversion'] = {'rho_std_kg_m3': rho_std, 'jg0_mean_m_s': float(ex['Q_g0_L_s'][:, 1].mean() * 1e-3 / A),
                              'jg0_table_m_s': '0.11 +- 0.01', 'mdot_g_mean_kg_s': float(ex['Q_g0_L_s'][:, 1].mean() * 1e-3 * rho_std)}
json.dump(res, open(out, 'w'), indent=1)
for k, v in res.items():
    print(k, ':', v)
