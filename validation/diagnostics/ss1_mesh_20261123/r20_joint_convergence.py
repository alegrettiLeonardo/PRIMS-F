"""Round 20 (P2.5): joint space-time analysis of the SS1 period with the effective time step.

usage: r20_joint_convergence.py OUT.json LABEL=PATH_TO_cycle_qualification.json:RUNLABEL:N ...

Model Q(h, dt) = Q_inf + C_h h^p + C_t dt_eff, h = 1/N (relative), dt_eff = simulated time / accepted
steps of the run (not dt max). For every p on a grid the three linear coefficients are fitted by least
squares; the reported p minimises the residual. The envelope is the range of Q_inf over the p values
whose residual is within a factor 2 of the minimum, and over leave-one-out refits. The interaction term
is not fitted; its size is judged from the separate temporal slopes of N51 and N101.
No extrapolation is reported when the fit residual exceeds the dispersion between cycles.
"""
import json, math, sys
import numpy as np

pts = []
for a in sys.argv[2:]:
    lab, rest = a.split('=', 1)
    path, rl, n = rest.rsplit(':', 2)
    d = json.load(open(path))['runs'][rl]
    s = d['summary']['period_s']
    pts.append({'label': lab, 'run': d['run'], 'N': int(n), 'h': 1.0 / int(n), 'dt_eff': d['dt_mean_s'], 'T': s['mean'],
                'T_min': s['min'], 'T_max': s['max'], 'cycles': s['n']})
H = np.array([p['h'] for p in pts]); D = np.array([p['dt_eff'] for p in pts]); T = np.array([p['T'] for p in pts])
disp = max(p['T_max'] - p['T_min'] for p in pts)


def fit(idx, pexp):
    A = np.column_stack([np.ones(len(idx)), H[idx] ** pexp, D[idx]])
    c, *_ = np.linalg.lstsq(A, T[idx], rcond=None)
    r = T[idx] - A @ c
    return c, float(np.sqrt(np.mean(r ** 2))), r


grid = np.linspace(0.3, 2.5, 221)
allidx = np.arange(len(pts))
res = [(p_, *fit(allidx, p_)[:2]) for p_ in grid]
pbest, cbest, rbest = min(res, key=lambda x: x[2])
_, _, resid = fit(allidx, pbest)
near = [x for x in res if x[2] <= 2 * rbest]
qinf_p = [x[1][0] for x in near]
loo = []
for k in range(len(pts)):
    idx = np.array([i for i in allidx if i != k])
    r2 = [(p_, *fit(idx, p_)[:2]) for p_ in grid]
    pb, cb, rb = min(r2, key=lambda x: x[2])
    loo.append({'left_out': pts[k]['label'], 'p': float(pb), 'T_inf': float(cb[0]), 'C_t': float(cb[2]), 'rms': rb})
out = {'points': pts, 'best': {'p': float(pbest), 'T_inf': float(cbest[0]), 'C_h': float(cbest[1]), 'C_t_s_per_s': float(cbest[2]), 'rms_s': rbest},
       'residuals': {pts[i]['label']: float(resid[i]) for i in range(len(pts))},
       'envelope_T_inf_s': [float(min(qinf_p + [l['T_inf'] for l in loo])), float(max(qinf_p + [l['T_inf'] for l in loo]))],
       'p_range_within_2x_rms': [float(min(x[0] for x in near)), float(max(x[0] for x in near))],
       'leave_one_out': loo, 'max_dispersion_between_established_cycles_s': disp,
       'fit_admissible': rbest <= disp}
json.dump(out, open(sys.argv[1], 'w'), indent=1)
print('points %d; best p = %.2f, T_inf = %.3f s, C_h = %.2f, C_t = %.2f s/s, rms %.3f s (dispersion between cycles %.3f s)' % (
    len(pts), pbest, cbest[0], cbest[1], cbest[2], rbest, disp))
print('p within 2x rms: %.2f-%.2f; envelope of T_inf (p range and leave-one-out): %.2f-%.2f s' % (
    out['p_range_within_2x_rms'][0], out['p_range_within_2x_rms'][1], out['envelope_T_inf_s'][0], out['envelope_T_inf_s'][1]))
for p in pts:
    print('  %-22s N=%3d dt_eff=%.4f T=%.3f  residual %+.3f' % (p['label'], p['N'], p['dt_eff'], p['T'], out['residuals'][p['label']]))
for l in loo:
    print('  leave out %-22s p=%.2f T_inf=%.3f C_t=%.2f rms=%.3f' % (l['left_out'], l['p'], l['T_inf'], l['C_t'], l['rms']))
