#!/usr/bin/env python3
"""R27.1 - (A) admissibility of the transition interval per inclination; (B) exploratory gas-limit extension of the
Bendiksen family with the profile/drift reduction of Shi et al. (SPE J. 2005, eqs. 4-5 with beta = alpha, and 14):
   C0s = A/(1+(A-1) gam^2), gam = clip((alpha-Bp)/(1-Bp),0,1), A = C0 of the Bendiksen-family branch
   Uds = Ud * (1-alpha C0s)/(alpha C0s sqrt(rho_g/rho_l) + 1 - alpha C0s)
NOT implemented in the solver: python evaluation of the mathematical admissibility only.
usage: mono_lim.py OUTDIR"""
import sys, os, math, csv
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import r271_closure as rc
from r271_closure import Variant, pencil

out = sys.argv[1]; os.makedirs(out, exist_ok=True)
P = 2.0e5
rl, rg = rc.eos(P)[:2]; r = rg / rl
vref = math.sqrt(rc.G * rc.D)
if os.environ.get('MONO_A','1')=='1':
    # ---------------- (A)
    rows = []
    for form in ('BBN', 'BBN_SIN2', 'B1984'):
        for blend in ('WLINEAR', 'SMOOTH', 'VBHERM'):
            v = Variant(form, blend)
            for thd in (5, 15, 30, 37.5, 45, 60, 75, 90):
                th = math.radians(thd)
                fa, fb = v.fint(th)
                fr = np.linspace(fa, fb, 2001)[1:-1]
                dg = np.array([v.g(x * vref, th)[2] for x in fr])
                gl = v.g((fa - 1e-9) * vref, th); gh = v.g((fb + 1e-9) * vref, th)
                # jump of the bubble velocity that the interval has to absorb (branches extrapolated to the middle)
                fm = 0.5 * (fa + fb); cl, ul, ch, uh = v.branches(th)
                J = ((ch - cl) * fm * vref + (uh - ul)) / vref
                cmax = max(cl, ch)
                wmin = {a: (a * (1 - r) * J / (1 - a * (1 - r) * cmax) if J > 0 and a * (1 - r) * cmax < 1 else float('nan')) for a in (0.5, 0.7, 0.8)}
                rows.append(dict(variant=v.name, theta_deg=thd, fr_a=fa, fr_b=fb, width=fb - fa, jump_vB_over_vref=J,
                                 max_dgdj=dg.max(), min_dgdj=dg.min(),
                                 alpha_c_min=(1.0 / ((1 - r) * dg.max()) if dg.max() > 0 else float('inf')),
                                 alpha_c_branches=1.0 / ((1 - r) * cmax),
                                 min_width_alpha0p5=wmin[0.5], min_width_alpha0p7=wmin[0.7], min_width_alpha0p8=wmin[0.8]))
    with open(os.path.join(out, 'transition_alpha_c.csv'), 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
    print('(A) alpha_c,min inside the transition interval (p = 2 bar):')
    for form in ('BBN', 'BBN_SIN2', 'B1984'):
        for thd in (15, 30, 45, 75, 90):
            q = [x for x in rows if x['variant'].startswith(form + '/') and x['theta_deg'] == thd]
            print('  %-9s th %4.1f  [%.2f,%.2f] J %+.3f  alpha_c,min %s  branches %.3f  width needed (a=0.7) %.2f' % (
                form, thd, q[0]['fr_a'], q[0]['fr_b'], q[0]['jump_vB_over_vref'],
                ' '.join('%s %.3f' % (x['variant'].split('/')[1][:3], x['alpha_c_min']) for x in q), q[0]['alpha_c_branches'], q[0]['min_width_alpha0p7']))



# ---------------- (B)
def gext(v, a, j, th, p, Bp):
    cd, ud, dg, kink = v.g(j, th)
    l, g_ = rc.eos(p)[:2]
    gam = min(max((a - Bp) / (1 - Bp), 0.0), 1.0)
    c = cd / (1 + (cd - 1) * gam * gam)
    F = (1 - a * c) / (a * c * math.sqrt(g_ / l) + 1 - a * c)
    return c * j + ud * F, c


def cls(v, a, j, th, p, Bp):
    g0, c = gext(v, a, j, th, p, Bp)
    hj, ha, hp = 1e-6, 1e-7, 1.0
    gj = (gext(v, a, j + hj, th, p, Bp)[0] - gext(v, a, j - hj, th, p, Bp)[0]) / (2 * hj)
    ga = (gext(v, a + ha, j, th, p, Bp)[0] - gext(v, a - ha, j, th, p, Bp)[0]) / (2 * ha)
    gp = (gext(v, a, j, th, p + hp, Bp)[0] - gext(v, a, j, th, p - hp, Bp)[0]) / (2 * hp)
    M, B = pencil(p, a, j, g0, gj, ga, gp)
    l, g_ = rc.eos(p)[:2]
    eps = (l - a * (l - g_) * gj) / l
    lam = np.linalg.eigvals(B @ np.linalg.inv(M))
    cx = np.max(np.abs(lam.imag)) > 1e-8 * max(1.0, np.max(np.abs(lam)))
    return eps, cx, lam, g0, c


alphas = np.concatenate([np.arange(0.02, 0.90, 0.02), np.arange(0.90, 0.99, 0.005), [0.99, 0.995, 0.999]])
frs = np.linspace(-6, 6, 121)
res = []
FAM = [('BBN', 'STEP', 'ABS'), ('B1984', 'SMOOTH', 'ABS')] if os.environ.get('MONO_A','1')=='1' else [('B1984', 'SMOOTH', 'B1984'), ('B1984', 'VBHERM', 'B1984')]
for form, blend, dn in FAM:
    v = Variant(form, blend, downflow=dn)
    for Bp in ((None, 0.3, 0.5, 0.6) if os.environ.get('MONO_A','1')=='1' else (0.5,)):
        for thd in (15, 45, 75, 90):
            th = math.radians(thd); n = nc = nce = 0; emin = 9.0; amin = 9.0; d2 = 0.0; mono = True; cmin = 1e9
            for a in alphas:
                prev = None
                for x in frs:
                    j = x * vref
                    if abs(abs(x) - 3.5) < 0.06 and blend == 'STEP':
                        continue
                    eps, cx, lam, g0, c = cls(v, a, j, th, P, 2.0 if Bp is None else Bp)
                    n += 1; emin = min(emin, eps)
                    if cx:
                        nc += 1; amin = min(amin, a); nce += eps > 0
                    else:
                        lr = np.sort(lam.real); d2 = max(d2, abs(lr[1] - g0)); cmin = min(cmin, 0.5 * (lr[2] - lr[0]))
            res.append(dict(family=v.name, shi_B=('C0s=1 (gamma=1)' if Bp is None else Bp), theta_deg=thd, states=n, non_hyperbolic=nc,
                            non_hyperbolic_with_eps_pos=int(nce), min_alpha_non_hyperbolic=(amin if nc else ''), min_eps=emin,
                            max_abs_lam2_minus_ug=d2, min_acoustic_half_spread=cmin))
            print('(B) %-13s B=%-5s th %2d: states %5d nonhyp %5d (eps>0: %d) min alpha nonhyp %s min eps %+.4f max|lam2-ug| %.2e c_min %.1f' % (
                v.name, res[-1]['shi_B'], thd, n, nc, nce, ('%.3f' % amin) if nc else '-', emin, d2, cmin))
with open(os.path.join(out, 'gas_limit_extension.csv' if os.environ.get('MONO_A','1')=='1' else 'gas_limit_extension_down.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(res[0])); w.writeheader(); w.writerows(res)
# Shi condition d(alpha C0)/d alpha > 0 requires B < (2-A)/A
for A in (1.05, 1.2):
    print('Shi condition B < (2-A)/A: A = %.2f -> B < %.3f' % (A, (2 - A) / A))
