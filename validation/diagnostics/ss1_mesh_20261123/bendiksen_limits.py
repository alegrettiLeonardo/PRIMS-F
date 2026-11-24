#!/usr/bin/env python3
"""Round 14 P0.3 / P1.1: the Bendiksen drift-flux closure as implemented (closure_riser = 2,
Balino, Burr & Nemoto 2010, eqs. 32-36) in conservative variables, checked with 40-digit
arithmetic (mpmath). No solver is called; optionally the accepted states of a solver run
(fields.csv) are checked against the closure.

Model (SI). EOS: rho_l = rho_l0 + (p - p0)/c_l^2, rho_g = p/c_g^2.
  U1 = (1 - a) rho_l, U2 = a rho_g, U3 = U1 u_l + U2 u_g,   j = (1 - a) u_l + a u_g,
  u_g = C_d j + U_d,  Fr = |j|/sqrt(g D):
     Fr <  3.5: C_d = 1.05 + 0.15 sin(theta), U_d = sqrt(g D)(0.35 sin(theta) + 0.54 cos(theta))
     Fr >= 3.5: C_d = 1.2,                    U_d = 0.35 sqrt(g D) sin(theta)
Recovery inside one branch (linear in the velocities):
  u_g = [U_d + C_d U3/rho_l] / [1 - C_d a (1 - rho_g/rho_l)],   u_l = (U3 - U2 u_g)/U1.
  => the closure is singular at a_c = 1/[C_d (1 - rho_g/rho_l)] (about 0.84): admissible a < a_c.
Flux F = (U1 u_l, U2 u_g, U1 u_l^2 + U2 u_g^2 + p).

Reported:
  A  limits a -> 0+: G_g/U2 -> C_d j0 + U_d (j0 = U3/U1) and lambda_2 -> the same value;
     limit a -> a_c-: velocities and eigenvalues;
  B  eigenvalues of dF/dU (40-digit differentiation) on a sweep of a: real or not, lambda_2;
  C  the Froude switch: jump of u_g at Fr = 3.5 and the interval of U3 with two roots or none;
  D  liquid reversal: u_l = [(1 - a C_d) j - a U_d]/(1 - a); line u_l = 0; regions; eigenvalues
     there; Wallis sum sqrt(j_g*) + sqrt(|j_l*|) of the countercurrent states (indicative only);
  E  (optional) every riser cell of a solver run: |u_g - (C_d j + U_d)|.
Usage: bendiksen_limits.py OUT.json [RUN_DIR]
"""
import csv
import json
import math
import os
import sys

import mpmath as mp

mp.mp.dps = 40
G, D = mp.mpf('9.81'), mp.mpf('0.05254')
RL0, P0, CL, CG = mp.mpf('997.05'), mp.mpf('101325'), mp.mpf('1498'), mp.mpf('343')
VREF = mp.sqrt(G * D)


def cdud(j, th):
    if abs(j) / VREF < mp.mpf('3.5'):
        return mp.mpf('1.05') + mp.mpf('0.15') * mp.sin(th), VREF * (mp.mpf('0.35') * mp.sin(th) + mp.mpf('0.54') * mp.cos(th)), 1
    return mp.mpf('1.2'), mp.mpf('0.35') * VREF * mp.sin(th), 2


def branch(b, th):
    if b == 1:
        return mp.mpf('1.05') + mp.mpf('0.15') * mp.sin(th), VREF * (mp.mpf('0.35') * mp.sin(th) + mp.mpf('0.54') * mp.cos(th))
    return mp.mpf('1.2'), mp.mpf('0.35') * VREF * mp.sin(th)


def pressure(u1, u2):
    a = RL0 - P0 / CL ** 2; q = u2 * (CG / CL) ** 2; b = a - u1 - q
    return (-b + mp.sqrt(b * b + 4 * a * q)) / 2 * CL ** 2


def recover(U, th, b):
    """Velocities with the coefficients of branch b (the caller checks that Fr agrees)."""
    u1, u2, u3 = U
    p = pressure(u1, u2); rl = RL0 + (p - P0) / CL ** 2; rg = p / CG ** 2
    al = u2 / rg
    cd, ud = branch(b, th)
    den = 1 - cd * al * (1 - rg / rl)
    ug = (ud + cd * u3 / rl) / den
    ul = (u3 - u2 * ug) / u1
    return dict(p=p, rl=rl, rg=rg, alpha=al, ug=ug, ul=ul, j=(1 - al) * ul + al * ug, den=den, cd=cd, ud=ud)


def consistent_branches(U, th):
    out = []
    for b in (1, 2):
        r = recover(U, th, b)
        fr = abs(r['j']) / VREF
        if (b == 1 and fr < mp.mpf('3.5')) or (b == 2 and fr >= mp.mpf('3.5')):
            out.append(b)
    return out


def flux(U, th, b):
    r = recover(U, th, b)
    return [U[0] * r['ul'], U[1] * r['ug'], U[0] * r['ul'] ** 2 + U[1] * r['ug'] ** 2 + r['p']]


def eigen(U, th, b):
    J = mp.matrix(3, 3)
    for k in range(3):
        for i in range(3):
            def f(x, k=k, i=i):
                V = list(U); V[k] = x
                return flux(V, th, b)[i]
            J[i, k] = mp.diff(f, U[k], h=abs(U[k]) * mp.mpf('1e-15') + mp.mpf('1e-25'))
    ev = mp.eig(J, left=False, right=False)
    return sorted([complex(e) for e in ev], key=lambda z: z.real)


def state(alpha, p, ul, th):
    """Conservative state with given alpha, pressure and liquid velocity (branch by Fr)."""
    rl = RL0 + (p - P0) / CL ** 2; rg = p / CG ** 2
    for b in (1, 2):
        cd, ud = branch(b, th)
        ug = (ud + cd * (1 - alpha) * ul) / (1 - cd * alpha)
        j = (1 - alpha) * ul + alpha * ug
        if (b == 1) == (abs(j) / VREF < mp.mpf('3.5')):
            return [(1 - alpha) * rl, alpha * rg, (1 - alpha) * rl * ul + alpha * rg * ug], b, ug, j
    return None, 0, None, None


def main():
    out = {}
    th = mp.radians(mp.mpf('72.75')); p = mp.mpf('222800')
    cd, ud = branch(1, th)
    # A: limits
    A = []
    for a in ('1e-2', '1e-4', '1e-8', '1e-12', '1e-16', '1e-22'):
        al = mp.mpf(a)
        U, b, ug, j = state(al, p, mp.mpf('0.4'), th)
        lam = eigen(U, th, b)
        lim = cd * (U[2] / U[0]) + ud
        A.append({'alpha': float(al), 'Gg_over_U2': float(flux(U, th, b)[1] / U[1]), 'Cd_j0_plus_Ud': float(lim),
                  'rel_diff': float(abs(flux(U, th, b)[1] / U[1] - lim) / lim), 'lambda2': lam[1].real,
                  'lambda2_minus_limit': float(mp.mpf(lam[1].real) - lim), 'max_imag': max(abs(z.imag) for z in lam)})
        print('A alpha %.0e: Gg/U2 %.12f, Cd j0 + Ud %.12f (rel %.1e); lambda2 %.10f; imag %.1e' % (
            A[-1]['alpha'], A[-1]['Gg_over_U2'], A[-1]['Cd_j0_plus_Ud'], A[-1]['rel_diff'], A[-1]['lambda2'], A[-1]['max_imag']))
    out['A_alpha_to_zero'] = A
    rg = p / CG ** 2; rl = RL0 + (p - P0) / CL ** 2
    ac = 1 / (cd * (1 - rg / rl))
    out['A_singular_alpha'] = {'alpha_c_branch1': float(ac), 'alpha_c_branch2': float(1 / (mp.mpf('1.2') * (1 - rg / rl))), 'one_over_Cd': float(1 / cd)}
    S = []
    for eps in ('1e-1', '1e-2', '1e-3', '1e-4'):
        al = ac - mp.mpf(eps)
        rgas = p / CG ** 2
        U = [(1 - al) * rl, al * rgas, mp.mpf('300')]
        r = recover(U, th, 1)
        S.append({'alpha_c_minus_alpha': float(mp.mpf(eps)), 'denominator': float(r['den']), 'ug': float(r['ug']), 'ul': float(r['ul'])})
        print('A alpha_c - alpha %s: denominator %.2e, u_g %.3e, u_l %.3e m/s' % (eps, S[-1]['denominator'], S[-1]['ug'], S[-1]['ul']))
    out['A_alpha_to_alpha_c'] = S
    # B: eigenvalues on a sweep
    B = []
    for a in (0.001, 0.05, 0.2, 0.45, 0.6, 0.75, 0.82):
        for ul in (0.4, 0.0, -0.3):
            U, b, ug, j = state(mp.mpf(a), p, mp.mpf(ul), th)
            if U is None:
                continue
            lam = eigen(U, th, b)
            B.append({'alpha': a, 'ul': ul, 'ug': float(ug), 'j': float(j), 'branch': b, 'lambda': [[z.real, z.imag] for z in lam],
                      'hyperbolic': bool(max(abs(z.imag) for z in lam) < 1e-9)})
    out['B_eigenvalues'] = B
    nh = [x for x in B if not x['hyperbolic']]
    print('B %d states, non-hyperbolic: %d; lambda2 range %.3f .. %.3f m/s' % (len(B), len(nh), min(x['lambda'][1][0] for x in B), max(x['lambda'][1][0] for x in B)))
    # C: the Froude switch
    jsw = mp.mpf('3.5') * VREF
    c1, d1 = branch(1, th); c2, d2 = branch(2, th)
    C = {'j_switch_m_s': float(jsw), 'ug_branch1': float(c1 * jsw + d1), 'ug_branch2': float(c2 * jsw + d2), 'jump_ug_m_s': float((c2 - c1) * jsw + d2 - d1), 'by_alpha': []}
    for a in (0.1, 0.3, 0.45, 0.6):
        al = mp.mpf(a); rgas = p / CG ** 2
        # U3 at which each branch sits exactly on the switch
        def u3_at(b):
            cdb, udb = branch(b, th)
            ug = cdb * jsw + udb
            ul = (jsw - al * ug) / (1 - al)
            return (1 - al) * rl * ul + al * rgas * ug
        lo, hi = sorted([u3_at(1), u3_at(2)])
        mid = [(1 - al) * rl, al * rgas, (lo + hi) / 2]
        C['by_alpha'].append({'alpha': a, 'U3_interval': [float(lo), float(hi)], 'relative_width': float((hi - lo) / hi), 'consistent_branches_inside': consistent_branches(mid, th)})
        print('C alpha %.2f: U3 in [%.3f, %.3f] (width %.2f %%): consistent branches inside = %s' % (a, lo, hi, 100 * float((hi - lo) / hi), C['by_alpha'][-1]['consistent_branches_inside']))
    out['C_froude_switch'] = C
    print('C switch at j = %.3f m/s: u_g jumps by %+.4f m/s (%.1f %%)' % (C['j_switch_m_s'], C['jump_ug_m_s'], 100 * C['jump_ug_m_s'] / C['ug_branch1']))
    # D: liquid reversal
    Dm = {'theta_deg': 72.75, 'Cd': float(cd), 'Ud_m_s': float(ud), 'line': [], 'states': []}
    for a in (0.05, 0.1, 0.2, 0.3, 0.4, 0.4293, 0.45, 0.5, 0.6, 0.7, 0.8):
        al = mp.mpf(a)
        jrev = al * ud / (1 - al * cd)
        Dm['line'].append({'alpha': a, 'j_at_ul_zero': float(jrev), 'jg_at_ul_zero': float(jrev)})
    w = mp.sqrt(G * D * (rl - rg))
    for a in (0.3, 0.4293, 0.45, 0.6):
        for jj in (0.4435, 0.3, 0.2, 0.1, 0.0, -0.1, -0.3, -0.5):
            al = mp.mpf(a); j = mp.mpf(jj)
            ug = cd * j + ud; ul = ((1 - al * cd) * j - al * ud) / (1 - al)
            U = [(1 - al) * rl, al * rg, (1 - al) * rl * ul + al * rg * ug]
            lam = eigen(U, th, 1)
            jg, jl = al * ug, (1 - al) * ul
            regime = 'cocurrent up' if ul > 0 and ug > 0 else ('countercurrent' if ul < 0 < ug else ('gas down' if ug <= 0 else 'liquid at rest'))
            wal = float(mp.sqrt(abs(jg) * mp.sqrt(rg) / w) + mp.sqrt(abs(jl) * mp.sqrt(rl) / w)) if ul < 0 < ug else None
            Dm['states'].append({'alpha': a, 'j': jj, 'ul': float(ul), 'ug': float(ug), 'regime': regime, 'lambda': [[z.real, z.imag] for z in lam],
                                 'hyperbolic': bool(max(abs(z.imag) for z in lam) < 1e-9), 'wallis_sum': wal, 'j_within_measured_bubble_law_domain': bool(j >= 0)})
    out['D_liquid_reversal'] = Dm
    cc = [x for x in Dm['states'] if x['regime'] == 'countercurrent']
    print('D reversal line j(u_l = 0): ' + ', '.join('a=%.2f: %.3f' % (x['alpha'], x['j_at_ul_zero']) for x in Dm['line'][::2]))
    print('D countercurrent states %d, hyperbolic %d, Wallis sum %.2f .. %.2f; with j >= 0: %d' % (
        len(cc), sum(x['hyperbolic'] for x in cc), min(x['wallis_sum'] for x in cc), max(x['wallis_sum'] for x in cc), sum(x['j_within_measured_bubble_law_domain'] for x in cc)))
    x = [s for s in Dm['states'] if s['alpha'] == 0.4293 and s['j'] == 0.4435][0]
    print('D at the Chexal refusal state (alpha 0.4293, j 0.4435): Bendiksen u_l = %+.4f, u_g = %.4f m/s (%s)' % (x['ul'], x['ug'], x['regime']))
    # E: solver states
    if len(sys.argv) > 2:
        rows = list(csv.DictReader(open(os.path.join(sys.argv[2], 'fields.csv'))))
        worst = 0.0; n = 0; frmax = 0.0; amax = 0.0; ulmin = 1e9
        for r in rows:
            t = float(r['theta_rad'])
            if t <= 0:
                continue
            a, ul, ug = float(r['alpha']), float(r['ul_m_s']), float(r['ug_m_s'])
            j = (1 - a) * ul + a * ug
            c, d, b = cdud(mp.mpf(j), mp.mpf(t))
            worst = max(worst, abs(ug - float(c * j + d))); n += 1
            frmax = max(frmax, abs(j) / float(VREF)); amax = max(amax, a); ulmin = min(ulmin, ul)
        out['E_solver_states'] = {'run': sys.argv[2], 'riser_cell_snapshots': n, 'max_abs_ug_minus_closure_m_s': worst, 'max_froude': frmax, 'max_alpha': amax, 'min_ul_m_s': ulmin}
        print('E %d riser cell snapshots: max |u_g - (C_d j + U_d)| = %.2e m/s; max Fr %.3f; max alpha %.4f; min u_l %.4f m/s' % (n, worst, frmax, amax, ulmin))
    json.dump(out, open(sys.argv[1], 'w'), indent=1)


if __name__ == '__main__':
    main()
