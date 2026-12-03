#!/usr/bin/env python3
"""R27.8 P3.4: growth rate and frequency of the early transient from a perturbed discrete steady state.

usage: r278_modal_fit.py OUT.json RUN_DIR T0 T1 [P_REF_PA] [SIGMA_LIN OMEGA_LIN]
Fits p(t) - c = A exp(sigma t) cos(omega t + phi) to the riser-base pressure of monitor.csv on [T0, T1] by nonlinear
least squares, started from the linear prediction (sigma, omega) when given, otherwise from an FFT peak. Reports the
fit, its residual and, for a linearity check, the amplitude at T0. Nothing is assumed about the regime that follows.
"""
import csv, json, math, sys
import numpy as np
from scipy.optimize import least_squares


def load(run):
    t, p = [], []
    with open(f'{run}/monitor.csv') as f:
        for r in csv.DictReader(f):
            t.append(float(r['time_s'])); p.append(float(r['p_riser_base_Pa']))
    return np.array(t), np.array(p)


def main(out, run, t0, t1, pref=None, s_lin=None, w_lin=None):
    t, p = load(run)
    m = (t >= float(t0)) & (t <= float(t1))
    tt, pp = t[m], p[m]
    c0 = float(pref) if pref not in (None, '', 'none') else float(np.mean(pp))
    y = pp - c0
    if w_lin is None:
        f = np.fft.rfftfreq(len(tt), d=np.mean(np.diff(tt)))
        a = np.abs(np.fft.rfft(y - y.mean())); w0 = 2 * math.pi * f[1 + np.argmax(a[1:])]; s0 = 0.0
    else:
        s0, w0 = float(s_lin), float(w_lin)
    tau = tt - tt[0]
    A0 = max(np.max(np.abs(y[: max(5, len(y) // 10)])), 1e-12)

    def res(x):
        A, s, w, ph, c = x
        return (A * np.exp(s * tau) * np.cos(w * tau + ph) + c) - y

    best = None
    for ph0 in np.linspace(-math.pi, math.pi, 8, endpoint=False):
        r = least_squares(res, [A0, s0, w0, ph0, 0.0], x_scale=[A0, 0.01, 0.05, 1.0, A0])
        if best is None or r.cost < best.cost:
            best = r
    A, s, w, ph, c = best.x
    rms = math.sqrt(np.mean(best.fun ** 2)); scale = math.sqrt(np.mean((y - y.mean()) ** 2))
    d = dict(run=run, window_s=[float(t0), float(t1)], p_ref_Pa=c0, sigma_fit_1_s=s, omega_fit_rad_s=abs(w),
             period_fit_s=2 * math.pi / abs(w), amplitude_at_t0_Pa=abs(A), offset_Pa=c,
             residual_rms_over_signal_rms=rms / scale if scale > 0 else None,
             sigma_lin_1_s=None if s_lin is None else float(s_lin),
             period_lin_s=None if w_lin is None else 2 * math.pi / float(w_lin))
    if s_lin is not None:
        d['sigma_rel_error'] = (s - float(s_lin)) / abs(float(s_lin))
        d['period_rel_error'] = (2 * math.pi / abs(w)) / (2 * math.pi / float(w_lin)) - 1
    json.dump(d, open(out, 'w'), indent=1)
    print(json.dumps(d))


if __name__ == '__main__':
    main(*sys.argv[1:])
