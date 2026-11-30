#!/usr/bin/env python3
"""R26 P3.1 step statistics per run (solver counters of run_status.txt + accepted-step sequence of steps.csv):
accepted / rejected steps, BDF2 steps, backward-Euler steps (event restarts, dissipation fallbacks, positivity and
failure restarts), Newton iterations, CPU, step-ratio statistics omega = dt_n/dt_{n-1}, fraction of accepted steps and
of physical time integrated with first order (counted from the counters; the per-step scheme is not written, so the
time fraction assumes the BE steps have the median step size -- stated in the output).
usage: r26_p3stats.py OUT.json LABEL=RUN_DIR ..."""
import gzip, json, os, sys
import numpy as np


def status(d):
    st = {}
    for l in open(os.path.join(d, 'run_status.txt'), errors='replace'):
        if '=' in l:
            k, v = l.strip().split('=', 1); st[k.strip()] = v.strip()
    return st


def steps(d):
    p = os.path.join(d, 'steps.csv')
    f = open(p) if os.path.exists(p) else gzip.open(p + '.gz', 'rt')
    h = f.readline().strip().split(',')
    a = np.array([[float(x) for x in l.split(',')[:3]] for l in f if l.strip()])
    return a


out = {}
for arg in sys.argv[2:]:
    lab, d = arg.split('=', 1)
    st = status(d); a = steps(d)
    t, dt = a[:, 1], a[:, 2]
    w = dt[1:] / dt[:-1]
    g = lambda k: int(float(st.get(k, 'nan'))) if st.get(k) not in (None, '') else None
    acc = g('accepted_steps'); be = g('bdf2_backward_euler_steps')
    dtm = float(np.median(dt))
    r = dict(run=d, termination=st.get('termination_reason'), t_end=float(t[-1]), time_scheme=st.get('time_scheme'),
             accepted=acc, rejected=g('rejected_steps'), bdf2_steps=g('bdf2_steps'), be_steps=be,
             event_restarts=g('bdf2_event_restarts'), dissipation_fallbacks=g('bdf2_dissipation_fallbacks'),
             positivity_restarts=g('bdf2_positivity_restarts'), failure_restarts=g('bdf2_failure_restarts'),
             newton=g('newton_iterations_total'), cpu_s=float(st.get('cpu_seconds', 'nan')),
             dt_median=dtm, dt_min=float(dt.min()), frac_steps_dt_below_median=float((dt < 0.999 * dtm).mean()),
             omega_ne1_frac=float((np.abs(w - 1) > 1e-9).mean()), omega_min=float(w.min()), omega_max=float(w.max()),
             omega_gt_1p5=int((w > 1.5).sum()))
    if acc and be is not None:
        r['first_order_step_frac'] = be / acc
        r['first_order_time_frac_est'] = be * dtm / max(t[-1], 1e-12)
    out[lab] = r
    print(f"{lab:<16} {r['time_scheme'] or '?':<5} acc {acc} rej {r['rejected']} BE {be} (ev {r['event_restarts']}, "
          f"diss {r['dissipation_fallbacks']}, pos {r['positivity_restarts']}, fail {r['failure_restarts']}) "
          f"1st-order {100 * r.get('first_order_step_frac', float('nan')):.2f}% steps | omega!=1 {100 * r['omega_ne1_frac']:.2f}% "
          f"[{r['omega_min']:.3g},{r['omega_max']:.3g}] dt<med {100 * r['frac_steps_dt_below_median']:.2f}% | newton {r['newton']} cpu {r['cpu_s']:.0f}")
json.dump(out, open(sys.argv[1], 'w'), indent=1)
