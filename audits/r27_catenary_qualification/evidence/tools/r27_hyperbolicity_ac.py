#!/usr/bin/env python3
"""R27 P2.4: hyperbolicity of the conservative drift-flux system (Burr: two mass balances + mixture momentum) with the
Bendiksen closure across the critical void alpha_c = 1/C0 of the long-bubble form (not covered by R26, alpha <= 0.8).
Same formulation and arithmetic as evidence/r26/tools/r26_hyperbolicity.py (40 digits, 4th-order central differences
of F(U)); branches away from the Fr band (Fr 3.3 low branch, 3.7 and 4.5 high branch).
usage: r27_hyperbolicity_ac.py OUT.json"""
import json, sys
import mpmath as mp
mp.mp.dps = 40
RL0, PL0, CL, RG_, T, G, D = mp.mpf('997.05'), mp.mpf('101325'), mp.mpf('1498'), mp.mpf('287.053'), mp.mpf('293.15'), mp.mpf('9.81'), mp.mpf('0.05254')
V = mp.sqrt(G * D)

def coef(j, th):
    fr = abs(j) / V; s, c = mp.sin(th), mp.cos(th)
    if fr < mp.mpf('3.5'):
        return mp.mpf('1.05') + mp.mpf('0.15') * s, V * (mp.mpf('0.35') * s + mp.mpf('0.54') * c)
    return mp.mpf('1.2'), mp.mpf('0.35') * V * s

def prim(U, th, jguess):
    U1, U2, U3 = U
    f = lambda p: U1 / (RL0 + (p - PL0) / CL ** 2) + U2 / (p / (RG_ * T)) - 1
    p = mp.findroot(f, mp.mpf('2.5e5'))
    rl = RL0 + (p - PL0) / CL ** 2; rg = p / (RG_ * T); a = U2 / rg
    H = lambda j: rl * j - a * (rl - rg) * (coef(j, th)[0] * j + coef(j, th)[1]) - U3
    j = mp.findroot(H, jguess, solver='secant')
    c0, vg = coef(j, th); ug = c0 * j + vg; ul = (j - a * ug) / (1 - a)
    return p, rl, rg, a, ul, ug, j

def flux(U, th, jg):
    p, rl, rg, a, ul, ug, j = prim(U, th, jg)
    return [U[0] * ul, U[1] * ug, rl * (1 - a) * ul ** 2 + rg * a * ug ** 2 + p]

def state(a, fr, th, p=mp.mpf('2.5e5')):
    rl = RL0 + (p - PL0) / CL ** 2; rg = p / (RG_ * T); j = fr * V
    c0, vg = coef(j, th); ug = c0 * j + vg; ul = (j - a * ug) / (1 - a)
    return [rl * (1 - a), rg * a, rl * (1 - a) * ul + rg * a * ug], j, c0

out = []
for thd in (10, 45, 75):
    th = mp.radians(thd)
    for fr in ('3.30', '3.70', '4.50'):
        fr_ = mp.mpf(fr)
        for a in ('0.70', '0.78', '0.80', '0.82', '0.83', '0.8333', '0.836', '0.84', '0.86', '0.88', '0.90', '0.93', '0.95'):
            a = mp.mpf(a)
            U, j, c0 = state(a, fr_, th)
            J = mp.matrix(3, 3)
            try:
                for k in range(3):
                    h = abs(U[k]) * mp.mpf('1e-12') + mp.mpf('1e-20')
                    fp = flux([U[i] + (h if i == k else 0) for i in range(3)], th, j)
                    fm = flux([U[i] - (h if i == k else 0) for i in range(3)], th, j)
                    fp2 = flux([U[i] + (2 * h if i == k else 0) for i in range(3)], th, j)
                    fm2 = flux([U[i] - (2 * h if i == k else 0) for i in range(3)], th, j)
                    for i in range(3):
                        J[i, k] = (8 * (fp[i] - fm[i]) - (fp2[i] - fm2[i])) / (12 * h)
            except (ValueError, ZeroDivisionError) as e:
                out.append(dict(theta_deg=thd, alpha=float(a), Fr=float(fr_), alpha_c=float(1 / c0), recovery='FAILED'))
                print(f'th {thd} Fr {fr} a {float(a):.4f} recovery failed'); continue
            ev = mp.eig(J, left=False, right=False)
            im = max(abs(mp.im(e)) for e in ev); re = sorted(float(mp.re(e)) for e in ev)
            p, rl, rg, a_, ul, ug, jj = prim(U, th, j)
            hyp = bool(im < mp.mpf('1e-20') * max(abs(e) for e in ev))
            out.append(dict(theta_deg=thd, alpha=float(a), Fr=float(fr_), alpha_c=float(1 / c0), alpha_over_alpha_c=float(a * c0),
                            u_g=float(ug), u_l=float(ul), eig_re=re, max_abs_imag=float(im), hyperbolic=hyp))
            print(f'th {thd:2d} Fr {fr} a {float(a):.4f} a/a_c {float(a*c0):.4f} u_l {float(ul):8.3f} u_g {float(ug):7.3f} '
                  f'eig {re[0]:9.2f} {re[1]:9.4f} {re[2]:9.2f} |Im| {float(im):.3e} {"HYP" if hyp else "COMPLEX"}', flush=True)
json.dump(out, open(sys.argv[1], 'w'), indent=1)
ok = [o for o in out if 'hyperbolic' in o]
print('states', len(out), 'recovered', len(ok), 'hyperbolic', sum(o['hyperbolic'] for o in ok))
nh = [o for o in ok if not o['hyperbolic']]
if nh: print('first non-hyperbolic alpha/alpha_c per (theta,Fr):', sorted({(o['theta_deg'], o['Fr'], round(min(x['alpha_over_alpha_c'] for x in nh if x['theta_deg']==o['theta_deg'] and x['Fr']==o['Fr']),4)) for o in nh}))
