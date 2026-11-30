#!/usr/bin/env python3
"""R26 P1.5: hyperbolicity of the conservative drift-flux system (Burr: two mass balances + mixture momentum) with
the Bendiksen closure, STEP and LINEAR transition, at states inside and outside the Fr band (3.495, 3.505).
U = (rho_l (1-a), rho_g a, rho_l (1-a) u_l + rho_g a u_g); F = (U1 u_l, U2 u_g, rho_l(1-a) u_l^2 + rho_g a u_g^2 + p);
liquid p = P_l0 + C_l^2 (rho_l - rho_l0) (C_l 1498 m/s), gas rho_g = p/(R T) (isothermal, Burr). Recovery U -> W by
the scalar pressure equation and H(j) = 0 (unique for alpha < alpha_c). dF/dU by 4th-order central differences in
40-digit arithmetic; eigenvalues of the 3x3 matrix. Sources (gravity, friction) do not enter the principal part.
usage: r26_hyperbolicity.py OUT.json"""
import json, sys
import mpmath as mp
mp.mp.dps = 40
RL0, PL0, CL, RG_, T, G, D = mp.mpf('997.05'), mp.mpf('101325'), mp.mpf('1498'), mp.mpf('287.053'), mp.mpf('293.15'), mp.mpf('9.81'), mp.mpf('0.05254')
V = mp.sqrt(G * D)


def coef(j, th, lin):
    fr = abs(j) / V; s, c = mp.sin(th), mp.cos(th)
    cl, ul = mp.mpf('1.05') + mp.mpf('0.15') * s, V * (mp.mpf('0.35') * s + mp.mpf('0.54') * c)
    ch, uh = mp.mpf('1.2'), mp.mpf('0.35') * V * s
    if lin and mp.mpf('3.495') < fr < mp.mpf('3.505'):
        w = (fr - mp.mpf('3.495')) / mp.mpf('0.01'); return (1 - w) * cl + w * ch, (1 - w) * ul + w * uh
    return (cl, ul) if fr < mp.mpf('3.5') else (ch, uh)


def prim(U, th, lin, jguess):
    U1, U2, U3 = U
    f = lambda p: U1 / (RL0 + (p - PL0) / CL ** 2) + U2 / (p / (RG_ * T)) - 1
    p = mp.findroot(f, mp.mpf('2.5e5'))
    rl = RL0 + (p - PL0) / CL ** 2; rg = p / (RG_ * T); a = U2 / rg
    H = lambda j: rl * j - a * (rl - rg) * (coef(j, th, lin)[0] * j + coef(j, th, lin)[1]) - U3
    j = mp.findroot(H, jguess, solver='secant')
    c0, vg = coef(j, th, lin); ug = c0 * j + vg; ul = (j - a * ug) / (1 - a)
    return p, rl, rg, a, ul, ug, j


def flux(U, th, lin, jguess):
    p, rl, rg, a, ul, ug, j = prim(U, th, lin, jguess)
    return [U[0] * ul, U[1] * ug, rl * (1 - a) * ul ** 2 + rg * a * ug ** 2 + p]


def state(a, fr, th, lin, p=mp.mpf('2.5e5')):
    rl = RL0 + (p - PL0) / CL ** 2; rg = p / (RG_ * T); j = fr * V
    c0, vg = coef(j, th, lin); ug = c0 * j + vg; ul = (j - a * ug) / (1 - a)
    return [rl * (1 - a), rg * a, rl * (1 - a) * ul + rg * a * ug], j


out = []
for thd in (10, 45, 75):
    th = mp.radians(thd)
    for a in ('0.05', '0.2', '0.4', '0.6', '0.8'):
        a = mp.mpf(a)
        for fr in ('3.30', '3.497', '3.500', '3.503', '3.70'):
            for lin in (False, True):
                fr_ = mp.mpf(fr)
                if not lin and mp.mpf('3.495') < fr_ < mp.mpf('3.505') and fr_ != mp.mpf('3.5'):
                    pass
                U, j = state(a, fr_, th, lin)
                J = mp.matrix(3, 3)
                try:
                    flux([U[0], U[1], U[2] * (1 - mp.mpf('2e-12'))], th, lin, j); flux([U[0], U[1], U[2] * (1 + mp.mpf('2e-12'))], th, lin, j)
                except (ValueError, ZeroDivisionError):
                    out.append(dict(theta_deg=thd, alpha=float(a), Fr=float(fr_), transition='LINEAR' if lin else 'STEP', recovery='NO_ROOT_NEARBY'))
                    print(f"th {thd:2d} a {float(a):.2f} Fr {fr} {'LIN ' if lin else 'STEP'} no conservative recovery in a 2e-12 neighbourhood", flush=True)
                    continue
                for k in range(3):
                    h = abs(U[k]) * mp.mpf('1e-12') + mp.mpf('1e-20')
                    fp = [flux([U[i] + (h if i == k else 0) for i in range(3)], th, lin, j) for _ in (0,)][0]
                    fm = [flux([U[i] - (h if i == k else 0) for i in range(3)], th, lin, j) for _ in (0,)][0]
                    fp2 = flux([U[i] + (2 * h if i == k else 0) for i in range(3)], th, lin, j)
                    fm2 = flux([U[i] - (2 * h if i == k else 0) for i in range(3)], th, lin, j)
                    for i in range(3):
                        J[i, k] = (8 * (fp[i] - fm[i]) - (fp2[i] - fm2[i])) / (12 * h)
                ev = mp.eig(J, left=False, right=False)
                im = max(abs(mp.im(e)) for e in ev); re = sorted(float(mp.re(e)) for e in ev)
                p, rl, rg, a_, ul, ug, jj = prim(U, th, lin, j)
                out.append(dict(theta_deg=thd, alpha=float(a), Fr=float(fr_), transition='LINEAR' if lin else 'STEP', u_g=float(ug), u_l=float(ul),
                                eig_re=re, max_abs_imag=float(im), hyperbolic=bool(im < mp.mpf('1e-20') * max(abs(e) for e in ev))))
                print(f"th {thd:2d} a {float(a):.2f} Fr {fr} {'LIN ' if lin else 'STEP'} u_g {float(ug):7.3f} eig {re[0]:9.2f} {re[1]:8.4f} {re[2]:9.2f} |Im| {float(im):.2e}", flush=True)
json.dump(out, open(sys.argv[1], 'w'), indent=1)
ok = [o for o in out if 'hyperbolic' in o]
print('hyperbolic in all recoverable states:', all(o['hyperbolic'] for o in ok), ' n =', len(ok), ' no-recovery states:', len(out) - len(ok))
