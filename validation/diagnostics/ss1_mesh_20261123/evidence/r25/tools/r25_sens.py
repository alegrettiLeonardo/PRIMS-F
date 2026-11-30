"""R25 P2.4: finite-difference sensitivity of the observable cycle metrics to the unknown equipment parameters around
E6 (one factor at a time, factor-4/10 steps in log parameter), scaled by a resolution of each observable, and its SVD.

Parameters (ln): V1 = S101 gas volume (0.5/2/8 m3, central), Kp_L = level gain (0.5/2/8, central), PC = pressure loop
(Kc 1/bar Ti 300 s -> Kc 4/bar Ti 60 s, one-sided, as ln Kc), dp_gl = gas-line drop at the mean flow (5 -> 50 Pa,
one-sided). Observables: T (s), dP_b (bar), P_s p-p (bar), lag of P_s max and min to the P_b minimum (s).
Resolution (scaling): T 1 s, dP_b 0.01 bar, P_s p-p 0.005 bar, lags 2 s (order of the experimental reading of
Fig. 10 and of the cycle-to-cycle dispersion). EXPLORATORY: large steps, nonlinear responses, synthetic base point.
usage: r25_sens.py DOE25_JSON OUT_JSON
"""
import json, sys
import numpy as np

d = json.load(open(sys.argv[1]))
obs = [('T_s', 1.0), ('Pb_p2p_bar', 0.01), ('Ps_p2p_bar', 0.005), ('Ps_max_lag_s', 2.0), ('Ps_min_lag_s', 2.0)]
base = d['E6']


def y(r):
    return np.array([r[k] for k, _ in obs], dtype=float)


sc = np.array([s for _, s in obs])
cols, names, notes = [], [], []
if 'S6_V05' in d and 'S6_V8' in d:
    cols.append((y(d['S6_V8']) - y(d['S6_V05'])) / (2 * np.log(4.0))); names.append('ln V1')
if 'S6_LCKP05' in d and 'S6_LCKP8' in d:
    cols.append((y(d['S6_LCKP8']) - y(d['S6_LCKP05'])) / (2 * np.log(4.0))); names.append('ln Kp_L')
if 'S6_PCFAST' in d:
    cols.append((y(d['S6_PCFAST']) - y(base)) / np.log(4.0)); names.append('ln Kc (Ti 300->60)')
if 'S6_GL50' in d and d['S6_GL50'].get('T_s') is not None:
    cols.append((y(d['S6_GL50']) - y(base)) / np.log(10.0)); names.append('ln dp_gl')
J = np.array(cols).T                      # raw sensitivities dy/dln(theta)
Js = J / sc[:, None]                      # in resolution units per unit ln(theta)
# primary SVD: robust observables only (T, dP_b, P_s p-p); the lag metrics jump between two shallow P_s minima
U, s, Vt = np.linalg.svd(Js[:3], full_matrices=False)
s_all = np.linalg.svd(Js, compute_uv=False)
# lag of P_s extrema changes sign (P_s max near the minimum): note the nonlinearity of the lag metrics
curv = {}
if 'S6_V05' in d and 'S6_V8' in d:
    curv['ln V1'] = ((y(d['S6_V8']) - 2 * y(base) + y(d['S6_V05'])) / np.log(4.0) ** 2 / sc).tolist()
if 'S6_LCKP05' in d and 'S6_LCKP8' in d:
    curv['ln Kp_L'] = ((y(d['S6_LCKP8']) - 2 * y(base) + y(d['S6_LCKP05'])) / np.log(4.0) ** 2 / sc).tolist()
out = {'observables': [k for k, _ in obs], 'scales': sc.tolist(), 'parameters': names, 'J_raw': J.tolist(),
       'J_scaled': Js.tolist(), 'singular_values_robust_T_dPb_Ps': s.tolist(), 'right_singular_vectors': Vt.tolist(),
       'singular_values_with_lags': s_all.tolist(),
       'condition_number': float(s[0] / s[-1]) if s[-1] > 0 else None, 'second_differences_scaled': curv,
       'distance_to_experiment_scaled_E6': ((y(base) - np.array([85.6, 0.51, 0.112, -10.0, 11.0])) / sc).tolist(),
       'note': 'EXPLORATORY: one-factor-at-a-time, factor 4/10 steps, synthetic base point; not a calibration'}
json.dump(out, open(sys.argv[2], 'w'), indent=1)
np.set_printoptions(precision=3, suppress=True, linewidth=140)
print('parameters:', names)
print('J (resolution units per unit ln theta), rows', [k for k, _ in obs]); print(Js)
print('singular values (T, dPb, Ps)', s, 'cond', out['condition_number'], '| with lags', s_all)
for i, v in enumerate(Vt):
    print('  v%d' % (i + 1), dict(zip(names, np.round(v, 3))))
print('second differences (scaled):', {k: np.round(v, 2).tolist() for k, v in curv.items()})
print('E6 - experiment (scaled):', np.round(out['distance_to_experiment_scaled_E6'], 1))
# linear extrapolation needed to close the period gap with each parameter alone (illustration only, not a fit)
for j, n in enumerate(names):
    if abs(J[0, j]) > 1e-9:
        print('  to move T by +12.55 s with %s alone: delta ln = %.1f (factor %.3g) -> dP_b change %.3f bar' % (n, 12.55 / J[0, j], np.exp(12.55 / J[0, j]), J[1, j] * 12.55 / J[0, j]))
