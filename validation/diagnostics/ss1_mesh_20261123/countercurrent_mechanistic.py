#!/usr/bin/env python3
"""Round 13 P1.3: prototype of slip closures for the inclined riser at the onset of liquid
flow reversal (the state where CHEXAL_1992 refuses: j_l -> 0-, j_g ~ 0.44-0.50 m/s,
alpha ~ 0.43-0.46, theta ~ 73 deg from the horizontal, D = 52.5 mm). Nothing here is used by
the solver, and no parameter is fitted to any SS1 period or amplitude.

B (mechanistic, separated flow). Steady, fully developed momentum balances of the two phases
along s (upwards, inclination theta from the horizontal):
    gas    : -A_g dp/ds - tau_wg S_g - tau_i S_i - rho_g A_g g sin(theta) = 0
    liquid : -A_l dp/ds - tau_wl S_l + tau_i S_i - rho_l A_l g sin(theta) = 0
  Eliminating dp/ds gives the relative-motion equilibrium (one equation, independent of the
  mixture momentum balance, which is their SUM and contains no interfacial shear):
    C = tau_wg S_g/A_g - tau_wl S_l/A_l + tau_i S_i (1/A_l + 1/A_g) - (rho_l - rho_g) g sin(theta) = 0
  with tau_wk = f_k rho_k u_k |u_k|/2, tau_i = f_i rho_g (u_g - u_l)|u_g - u_l|/2 (Fanning,
  f_i = f_g: smooth interface), stratified geometry of a circular pipe. The dissipation
  tau_wl u_l S_l + tau_wg u_g S_g + tau_i (u_g - u_l) S_i is non-negative term by term.

A (drift flux, intermittent flow): u_g = C_d j + U_d with Bendiksen's (1984) coefficients as
  used by Balino, Burr & Nemoto (2010, eqs. 32-36); j = j_l + j_g.

Reported: roots alpha of B for given (j_l, j_g) and their number; the fold (no steady
solution beyond it: flooding) for a set of j_l; the void fraction of A and B at the refusal
state against the state's own alpha (CHEXAL_1992 at j_l = 0+); relaxation scales of B.

Usage: countercurrent_mechanistic.py OUT.json [OUT.png]
"""
import json
import math
import sys

G = 9.81
D = 0.0525
RHO_L, MU_L, MU_G = 997.05, 1.0e-3, 1.8e-5
EPS_REL = 0.0                      # hydraulically smooth (prototype)
STATE = {'theta_deg': 72.75, 'alpha': 0.4293, 'p_Pa': 222.8e3, 'j_g': 0.4435, 'rho_g': 1.893}   # DLT_N51, 64.49 s, refusal cell


def fanning(re):
    re = max(re, 1e-12)
    if re < 2000.0:
        return 16.0 / re
    ft = lambda r: 0.25 / (1.8 * math.log10((EPS_REL / 3.7) ** 1.11 + 6.9 / r)) ** 2   # Haaland / 4
    if re > 2300.0:
        return ft(re)
    return ((re - 2000.0) * ft(2300.0) + (2300.0 - re) * 16.0 / 2000.0) / 300.0


def geometry(alpha):
    """Stratified circular geometry: half-angle beta of the liquid segment."""
    hl = 1.0 - alpha
    lo, hi = 0.0, math.pi
    for _ in range(80):
        b = 0.5 * (lo + hi)
        if (b - math.sin(b) * math.cos(b)) / math.pi > hl:
            hi = b
        else:
            lo = b
    b = 0.5 * (lo + hi)
    area = math.pi * D * D / 4
    return {'A_l': hl * area, 'A_g': alpha * area, 'S_l': b * D, 'S_g': (math.pi - b) * D, 'S_i': D * math.sin(b)}


def relative_equilibrium(alpha, jl, jg, theta, rho_g):
    g = geometry(alpha)
    ul, ug = jl / (1.0 - alpha), jg / alpha
    dl = 4 * g['A_l'] / g['S_l']
    dg = 4 * g['A_g'] / (g['S_g'] + g['S_i'])
    fl = fanning(RHO_L * abs(ul) * dl / MU_L)
    fg = fanning(rho_g * abs(ug) * dg / MU_G)
    twl = fl * RHO_L * ul * abs(ul) / 2
    twg = fg * rho_g * ug * abs(ug) / 2
    ti = fg * rho_g * (ug - ul) * abs(ug - ul) / 2
    c = twg * g['S_g'] / g['A_g'] - twl * g['S_l'] / g['A_l'] + ti * g['S_i'] * (1 / g['A_l'] + 1 / g['A_g']) \
        - (RHO_L - rho_g) * G * math.sin(theta)
    return c, {'u_l': ul, 'u_g': ug, 'tau_wl': twl, 'tau_wg': twg, 'tau_i': ti, **g}


def roots_b(jl, jg, theta, rho_g, n=4000):
    xs = [1e-5 + (1 - 2e-5) * k / n for k in range(n + 1)]
    vals = [relative_equilibrium(a, jl, jg, theta, rho_g)[0] for a in xs]
    out = []
    for k in range(n):
        if vals[k] == 0.0 or vals[k] * vals[k + 1] < 0:
            lo, hi, flo = xs[k], xs[k + 1], vals[k]
            for _ in range(70):
                m = 0.5 * (lo + hi); fm = relative_equilibrium(m, jl, jg, theta, rho_g)[0]
                if fm * flo <= 0:
                    hi = m
                else:
                    lo, flo = m, fm
            out.append(0.5 * (lo + hi))
    return out


def alpha_bendiksen(jl, jg, theta):
    j = jl + jg
    vref = math.sqrt(G * D)
    if abs(j) / vref < 3.5:
        cd, ud = 1.05 + 0.15 * math.sin(theta), vref * (0.35 * math.sin(theta) + 0.54 * math.cos(theta))
    else:
        cd, ud = 1.2, 0.35 * vref * math.sin(theta)
    ug = cd * j + ud
    return jg / ug if ug > 0 else float('nan'), cd, ud


def fold_jg(jl, theta, rho_g):
    """Largest j_g with two steady separated countercurrent solutions: the thin falling film and
    the gas-supported thick layer merge there (fold); beyond it there is no steady solution."""
    jg, last = 0.5, None
    while jg < 400.0:
        if len(roots_b(jl, jg, theta, rho_g, 800)) >= 2:
            last = jg
        elif last is not None:
            lo, hi = last, jg
            for _ in range(30):
                m = 0.5 * (lo + hi)
                if len(roots_b(jl, m, theta, rho_g, 800)) >= 2:
                    lo = m
                else:
                    hi = m
            return 0.5 * (lo + hi)
        jg *= 1.25
    return float('nan')


def main():
    th = math.radians(STATE['theta_deg']); rg = STATE['rho_g']; jg0 = STATE['j_g']
    res = {'state': STATE, 'parameters': {'D': D, 'rho_l': RHO_L, 'mu_l': MU_L, 'mu_g': MU_G, 'f_i': 'f_g (smooth)', 'wall': 'smooth'}}
    rows = []
    for jl in (0.0, -1e-4, -1e-3, -1e-2, -5e-2, -0.1, -0.2):
        rb = roots_b(jl, jg0, th, rg)
        ab, cd, ud = alpha_bendiksen(jl, jg0, th)
        det = []
        for a in rb:
            _, d = relative_equilibrium(a, jl, jg0, th, rg)
            tau = RHO_L * abs(d['u_l']) * d['A_l'] / max(abs(d['tau_wl']) * d['S_l'], 1e-300)
            det.append({'alpha': a, 'u_l': d['u_l'], 'u_g': d['u_g'], 'relaxation_time_s': tau, 'development_length_m': abs(d['u_l']) * tau})
        rows.append({'j_l': jl, 'j_g': jg0, 'B_separated_roots': det, 'A_bendiksen_alpha': ab, 'C_d': cd, 'U_d': ud})
        print('j_l %+8.4f: B roots alpha = %s | A (Bendiksen) alpha = %.4f | state alpha (Chexal, j_l = 0+) = %.4f' % (
            jl, ', '.join('%.4f (u_l %+.3f, tau %.3f s)' % (d['alpha'], d['u_l'], d['relaxation_time_s']) for d in det) or 'none', ab, STATE['alpha']))
    res['at_refusal_state'] = rows
    fold = []
    for jl in (-0.01, -0.02, -0.05, -0.1, -0.2, -0.4):
        jgf = fold_jg(jl, th, rg)
        w = math.sqrt(G * D * (RHO_L - rg))
        fold.append({'j_l': jl, 'j_g_fold': jgf, 'jl_star': abs(jl) * math.sqrt(RHO_L) / w, 'jg_star': jgf * math.sqrt(rg) / w,
                     'wallis_sum_sqrt': math.sqrt(jgf * math.sqrt(rg) / w) + math.sqrt(abs(jl) * math.sqrt(RHO_L) / w)})
        print('fold: j_l %+.3f -> j_g,max %.3f m/s (j_g* %.3f, j_l* %.4f, sqrt sum %.3f)' % (jl, jgf, fold[-1]['jg_star'], fold[-1]['jl_star'], fold[-1]['wallis_sum_sqrt']))
    res['B_fold_flooding'] = fold
    # multiplicity along j_g for one j_l
    mult = []
    for k in range(1, 41):
        jg = 0.05 * k * 4
        mult.append({'j_g': jg, 'roots': roots_b(-0.05, jg, th, rg, 1500)})
    res['B_multiplicity_jl_-0.05'] = mult
    json.dump(res, open(sys.argv[1], 'w'), indent=1)
    if len(sys.argv) > 2:
        import matplotlib
        matplotlib.use('Agg')
        import matplotlib.pyplot as plt
        fig, ax = plt.subplots(1, 2, figsize=(11, 4.2))
        for jl, col in ((-0.01, '#2a78d6'), (-0.05, '#eb7f1c'), (-0.2, '#1a9e6f')):
            xs, ys = [], []
            for k in range(1, 200):
                jg = 0.1 * k
                for a in roots_b(jl, jg, th, rg, 1200):
                    xs.append(jg); ys.append(a)
            ax[0].plot(xs, ys, '.', ms=2.5, color=col, label='B separated, j_l = %g m/s' % jl)
        jgs = [0.02 * k for k in range(1, 400)]
        ax[0].plot(jgs, [alpha_bendiksen(-0.01, x, th)[0] for x in jgs], color='#444444', lw=1.5, label='A drift flux (Bendiksen), j_l = -0.01 m/s')
        ax[0].plot([jg0], [STATE['alpha']], 'k*', ms=11, label='refusal state (Chexal, j_l = 0+)')
        ax[0].set_xlabel('j_g (m/s)'); ax[0].set_ylabel('void fraction alpha (-)'); ax[0].set_xlim(0, 20); ax[0].set_ylim(0, 1)
        ax[0].set_title('Roots of the slip closures, theta = %.1f deg, D = 52.5 mm' % STATE['theta_deg'], fontsize=10)
        ax[0].legend(fontsize=7, loc='lower right'); ax[0].grid(alpha=0.3)
        ax[1].plot([f['jl_star'] ** 0.5 for f in fold], [f['jg_star'] ** 0.5 for f in fold], 'o-', color='#2a78d6')
        ax[1].set_xlabel('sqrt(j_l*)'); ax[1].set_ylabel('sqrt(j_g*) at the fold'); ax[1].grid(alpha=0.3)
        ax[1].set_title('Fold of the separated-flow solution (flooding limit of B)', fontsize=10)
        fig.tight_layout(); fig.savefig(sys.argv[2], dpi=130)


if __name__ == '__main__':
    main()
