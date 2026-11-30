#!/usr/bin/env python3
"""Round 15 P0.4/P0.5: mathematical qualification of the Chexal (1992) closure inside the
conservative system, and the diagnostic of riser-averaged coefficients (Nemoto, 2008, sec. 3.4).
Usage: chexal_qualification.py FIELDS.csv OUT.json OUT.png [REFDIR]
Everything is independent of the solver (chexal_ref.paper_eval, 30 digits where it matters)."""
import sys, json, math, csv
sys.path.insert(0, sys.argv[4] if len(sys.argv) > 4 else '.')
import mpmath as mp
from chexal_ref import paper_eval, Domain
mp.mp.dps = 30
fields, out, png = sys.argv[1:4]
D, G, MUL, MUG, SIG = '0.05254', '9.81', '0.89e-3', '1.85e-5', '0.0728'
RL0, P0, CL, CG = mp.mpf('997.05'), mp.mpf('101325'), mp.mpf('1498'), mp.mpf('343')
F = mp.mpf


def coef(a, jl, jg, th, rl, rg, mpm=True):
    return paper_eval(a, jl, jg, th, rl, rg, F(D) if mpm else float(D), F(G) if mpm else float(G), F(MUL) if mpm else float(MUL),
                      F(MUG) if mpm else float(MUG), F(SIG) if mpm else float(SIG), policy='pclv', mp=mpm)   # 'pclv' only so that root iterations may overshoot j_l < 0; every reported state has j_l > 0


def ug_of_j(a, j, th, rl, rg, guess=None):
    """u_g(j) at fixed alpha: root of u = C0(jl,jg) j + Vgj(jl,jg), jl = j - a u, jg = a u."""
    def g(u):
        c0, v = coef(a, j - a * u, a * u, th, rl, rg)
        return u - (c0 * j + v)
    return mp.findroot(g, guess if guess is not None else F('1.2') * j + F('0.4'), tol=F(10) ** -25)


res = {}
RL, RG = F('997.1'), F('1.88')
# ---- 1. derivative identity and monotonicity of H(j) = rho_l j - a (rho_l-rho_g) u_g(j) - U3
ident = []; mono = dict(min_dH_dj_over_rhol=None, n=0)
dH_min = None
for th in (F('17.25'), F('87.67'), F(0)):
    for a in (F('0.05'), F('0.2'), F('0.43'), F('0.6'), F('0.72'), F('0.9')):
        for j in (F('0.3'), F('0.6'), F('1.0'), F('2.5')):
            try:
                u = ug_of_j(a, j, th, RL, RG)
            except Exception:                     # noqa
                continue
            if j - a * u < 0:                     # beyond liquid reversal: not in the cocurrent domain
                continue
            dnum = mp.diff(lambda x: ug_of_j(a, x, th, RL, RG, u), j, h=j * F('1e-9'))
            jl, jg = j - a * u, a * u
            h1 = F('1e-9')
            c0, v = coef(a, jl, jg, th, RL, RG)
            dl = [(p - m) / (2 * h1 * max(abs(jl), F('1e-3'))) for p, m in zip(coef(a, jl + h1 * max(abs(jl), F('1e-3')), jg, th, RL, RG),
                                                                           coef(a, jl - h1 * max(abs(jl), F('1e-3')), jg, th, RL, RG))]
            dg = [(p - m) / (2 * h1 * jg) for p, m in zip(coef(a, jl, jg * (1 + h1), th, RL, RG), coef(a, jl, jg * (1 - h1), th, RL, RG))]
            dform = (c0 + j * dl[0] + dl[1]) / (1 - a * (j * (dg[0] - dl[0]) + (dg[1] - dl[1])))
            dH = RL - a * (RL - RG) * dnum
            mono['n'] += 1
            if dH_min is None or dH / RL < dH_min[0]:
                dH_min = (dH / RL, float(th), float(a), float(j))
            if len(ident) < 8 and a in (F('0.43'), F('0.72')) and j in (F('0.6'), F('2.5')):
                ident.append(dict(theta_v=float(th), alpha=float(a), j=float(j), dug_dj_numeric=float(dnum), dug_dj_formula=float(dform),
                                  rel_diff=float(abs(dnum - dform) / abs(dnum)), dH_dj_over_rhol=float(dH / RL)))
mono['min_dH_dj_over_rhol'] = dict(value=float(dH_min[0]), theta_v=dH_min[1], alpha=dH_min[2], j=dH_min[3])
res['derivative_identity'] = ident; res['monotonicity_cocurrent_up'] = mono
# ---- 2. phase limits at fixed j
lim = []
for th in (F('17.25'), F(0)):
    j = F('0.6')
    for k in (2, 4, 6, 8, 10):
        a1 = 1 - F(10) ** -k; a0 = F(10) ** -k
        c0, v = coef(a1, j * (1 - a1), j * a1, th, RL, RG)       # near pure gas the liquid flux is the small one
        c00, v00 = coef(a0, j, F(0) + a0 * (j + F('0.5')), th, RL, RG)
        lim.append(dict(theta_v=float(th), k=k, one_minus_alpha=float(1 - a1), C0_minus_1=float(c0 - 1), Vgj=float(v), ug_minus_j=float(c0 * j + v - j),
                        alpha0=float(a0), C0_at_alpha0=float(c00), Vgj_at_alpha0=float(v00)))
res['limits'] = lim
# ---- 3. hyperbolicity of the conservative system (barotropic gas, linear liquid EOS of the deck)
SCU, SCR = F('0.53'), F('997.05')


def prim(U, th, guess):
    """U = (m_l, m_g, q) SI -> alpha, p, jl, jg, u_g."""
    ml, mg, q = U
    # (1 - mg Cg^2/p)(rl0 + (p-P0)/Cl^2) = ml  ->  quadratic in p
    A_, B_, C_ = 1 / CL ** 2, RL0 - P0 / CL ** 2 - mg * CG ** 2 / CL ** 2 - ml, -mg * CG ** 2 * (RL0 - P0 / CL ** 2)
    p = (-B_ + mp.sqrt(B_ * B_ - 4 * A_ * C_)) / (2 * A_)
    rg = p / CG ** 2; rl = RL0 + (p - P0) / CL ** 2; a = mg / rg

    def h(j):
        u = ug_of_j(a, j, th, rl, rg, guess)
        return rl * j - a * (rl - rg) * u - q
    j = mp.findroot(h, (q + a * (rl - rg) * guess) / rl, tol=F(10) ** -24)
    u = ug_of_j(a, j, th, rl, rg, guess)
    return a, p, j - a * u, a * u, u, rl, rg


def flux(U, th, guess):
    a, p, jl, jg, u, rl, rg = prim(U, th, guess)
    return [rl * jl, rg * jg, rl * jl * jl / (1 - a) + rg * jg * u + p], u


def eigs(a, p, jl, th, sides=(1, 1, 1)):
    rg = p / CG ** 2; rl = RL0 + (p - P0) / CL ** 2
    # consistent jg from the closure at this (alpha, jl)
    def g(x):
        c0, v = coef(a, jl, x, th, rl, rg)
        return x - a * (c0 * (jl + x) + v)
    jg = mp.findroot(g, a * (F('1.2') * jl + F('0.5')), tol=F(10) ** -25)
    U = [(1 - a) * rl, a * rg, rl * jl + rg * jg]; u0 = jg / a
    J = mp.zeros(3, 3)
    for k in range(3):
        h = max(abs(U[k]), F('1e-3')) * F('1e-10')
        if sides[k] == 0:
            Up = list(U); Um = list(U); Up[k] += h; Um[k] -= h
            fp, _ = flux(Up, th, u0); fm, _ = flux(Um, th, u0)
            col = [(x - y) / (2 * h) for x, y in zip(fp, fm)]
        else:
            Up = list(U); Up[k] += sides[k] * h
            fp, _ = flux(Up, th, u0); f0, _ = flux(U, th, u0)
            col = [(x - y) / (sides[k] * h) for x, y in zip(fp, f0)]
        for i in range(3): J[i, k] = col[i]
    ev = mp.eig(J, left=False, right=False)
    ev = sorted(ev, key=lambda z: mp.re(z))
    return ev, u0, jg


hyp = []; nreal = 0
for th in (F('17.25'), F('87.67')):
    for a in (F('0.05'), F('0.2'), F('0.43'), F('0.6'), F('0.9')):
        for jl in (F('0.01'), F('0.2'), F('0.53'), F('1.0')):
            try:
                ev, u0, jg = eigs(a, F('2.2e5'), jl, th, sides=(0, 0, 0))
            except Exception as e:                # noqa
                hyp.append(dict(theta_v=float(th), alpha=float(a), jl=float(jl), error=str(e)[:50])); continue
            im = max(abs(mp.im(z)) for z in ev); nreal += int(im < F('1e-12'))
            hyp.append(dict(theta_v=float(th), alpha=float(a), jl=float(jl), jg=float(jg), ug=float(u0), lam=[float(mp.re(z)) for z in ev],
                            max_imag=float(im), lam2_minus_ug=float(mp.re(ev[1]) - u0)))
res['hyperbolicity'] = dict(n=len(hyp), n_real=nreal, states=hyp)
# kinks: L cap (alpha = (1/1.15)^(1/0.45)), Reynolds caps (|Re| = 60000 ln 4)
ak = (1 / F('1.15')) ** (1 / F('0.45')); jk = 60000 * mp.log(4) * F(MUL) / (F('997.1') * F(D))
kinks = []
for name, a, jl, k in (('L = 1 (vertical component), alpha_k', ak, F('0.2'), 0), ('B1 = 0.8 and C3 = 0.5, j_l,k', F('0.3'), jk, 2)):
    row = dict(kink=name, alpha=float(a), jl=float(jl))
    for side, lab in ((-1, 'below'), (1, 'above')):
        aa = a * (1 + side * F('1e-7')) if k == 0 else a
        jj = jl * (1 + side * F('1e-7')) if k == 2 else jl
        s = [0, 0, 0]
        ev, u0, jg = eigs(aa, F('2.2e5'), jj, F('17.25'), sides=tuple(s))
        row['lam2_' + lab] = float(mp.re(ev[1])); row['ug_' + lab] = float(u0)
    row['lam2_jump'] = row['lam2_above'] - row['lam2_below']
    kinks.append(row)
res['kinks'] = kinks
# ---- 4. P0.5: riser-averaged coefficients on the frozen state before the 1071 refusal
rows = [r for r in csv.reader(open(fields))][1:]
tlast = rows[-1][0]
prof = [[float(x) for x in r] for r in rows if r[0] == tlast and float(r[2]) > 0.0]
loc = []
for (t, s, th, a, hl, p, ul, ug, rl, rg) in prof:
    thv = 90.0 - math.degrees(th)
    c0, v = paper_eval(a, (1 - a) * ul, a * ug, thv, rl, rg, float(D), float(G), float(MUL), float(MUG), float(SIG))
    loc.append(dict(s=s, theta_h_deg=math.degrees(th), alpha=a, ul=ul, ug=ug, C0=c0, Vgj=v, res=c0 * ((1 - a) * ul + a * ug) + v - ug, rl=rl, rg=rg))
n = len(loc); c0m = sum(x['C0'] for x in loc) / n; vm = sum(x['Vgj'] for x in loc) / n
for x in loc:
    a, rl, rg = x['alpha'], x['rl'], x['rg']
    q = rl * (1 - a) * x['ul'] + rg * a * x['ug']
    j = (q + a * (rl - rg) * vm) / (rl - a * (rl - rg) * c0m)          # recovery with constant averaged coefficients
    ugm = c0m * j + vm
    x['ug_avg'] = ugm; x['ul_avg'] = (j - a * ugm) / (1 - a)
res['nemoto_frozen_state'] = dict(time_s=float(tlast), n_riser_cells=n, C0_mean=c0m, Vgj_mean=vm,
                                  C0_min=min(x['C0'] for x in loc), C0_max=max(x['C0'] for x in loc),
                                  Vgj_min=min(x['Vgj'] for x in loc), Vgj_max=max(x['Vgj'] for x in loc),
                                  max_abs_closure_residual=max(abs(x['res']) for x in loc),
                                  ul_local_min=min(x['ul'] for x in loc), ul_avg_min=min(x['ul_avg'] for x in loc),
                                  max_abs_dug=max(abs(x['ug_avg'] - x['ug']) for x in loc), max_abs_dul=max(abs(x['ul_avg'] - x['ul']) for x in loc),
                                  cells_with_ul_avg_negative=sum(1 for x in loc if x['ul_avg'] < 0), profile=loc)
# ---- 5. P0.5: steady riser, local versus averaged coefficients (SS1 inflow; catenary X, Z of the deck)
X, Z, PS, JL, GG = 6.435, 9.886, 208000.0, 0.53, 0.1324434043053912
lo, hi = 1e-3, 1e3
for _ in range(200):
    m = 0.5 * (lo + hi)
    if m * (math.cosh(X / m) - 1) > Z: lo = m
    else: hi = m
ac = 0.5 * (lo + hi); st = ac * math.sinh(X / ac); NN = 51
ss = [st * (k + 0.5) / NN for k in range(NN)]; ths = [math.atan(s / ac) for s in ss]


def steady(mode):
    c0b = vb = None; hist = []
    for it in range(60):
        p = PS; out_ = []
        for k in reversed(range(NN)):
            rl = 997.05 + (p - 101325.0) / 1498.0 ** 2; rg = p / 343.0 ** 2; jg = GG / rg; j = JL + jg
            a = 0.3
            for _ in range(200):
                c0, v = paper_eval(a, JL, jg, 90.0 - math.degrees(ths[k]), rl, rg, float(D), float(G), float(MUL), float(MUG), float(SIG))
                cu, vu = (c0, v) if (mode == 'local' or c0b is None) else (c0b, vb)
                an = jg / (cu * j + vu)
                if abs(an - a) < 1e-14: break
                a = an
            rm = rl * (1 - a) + rg * a; re = rm * 0.05254 * j / (0.89e-3 * (1 - a) + 1.85e-5 * a)
            f = 0.25 * (-1.8 * math.log10((4.6e-5 / 0.05254 / 3.7) ** 1.11 + 6.9 / re)) ** -2 / 4.0      # Haaland, Fanning
            out_.append(dict(s=ss[k], alpha=a, p=p, C0=c0, Vgj=v, ug=jg / a, jg=jg))
            p += rm * (9.81 * math.sin(ths[k]) + 2 * f * j * abs(j) / 0.05254) * st / NN
        c0n = sum(x['C0'] for x in out_) / NN; vn = sum(x['Vgj'] for x in out_) / NN
        hist.append((c0n, vn, p))
        if mode == 'local' or (c0b is not None and abs(c0n - c0b) < 1e-13 and abs(vn - vb) < 1e-13): break
        c0b, vb = c0n, vn
    return out_[::-1], p, len(hist), c0n, vn


pl, pbl, _, c0l, vl = steady('local'); pa, pba, nit, c0a, va = steady('avg')
res['nemoto_steady'] = dict(p_base_local=pbl, p_base_avg=pba, dp_base=pba - pbl, iterations_avg=nit, C0_mean=c0a, Vgj_mean=va,
                            C0_range_local=[min(x['C0'] for x in pl), max(x['C0'] for x in pl)], Vgj_range_local=[min(x['Vgj'] for x in pl), max(x['Vgj'] for x in pl)],
                            alpha_base_local=pl[0]['alpha'], alpha_base_avg=pa[0]['alpha'], alpha_top_local=pl[-1]['alpha'], alpha_top_avg=pa[-1]['alpha'],
                            gas_volume_fraction_local=sum(x['alpha'] for x in pl) / NN, gas_volume_fraction_avg=sum(x['alpha'] for x in pa) / NN,
                            max_abs_dalpha=max(abs(x['alpha'] - y['alpha']) for x, y in zip(pl, pa)))
json.dump(res, open(out, 'w'), indent=1)
print('identity', [(x['theta_v'], x['alpha'], x['j'], '%.3e' % x['rel_diff'], '%.4f' % x['dH_dj_over_rhol']) for x in ident])
print('monotone', mono)
print('limits', [(x['theta_v'], x['k'], '%.3e' % x['C0_minus_1'], '%.3e' % x['Vgj'], '%.3e' % x['ug_minus_j'], '%.4f' % x['C0_at_alpha0'], '%.4f' % x['Vgj_at_alpha0']) for x in lim])
print('hyperbolic', nreal, 'of', len(hyp), 'max imag', max(x.get('max_imag', 0) for x in hyp), 'lam2-ug range', min(x['lam2_minus_ug'] for x in hyp if 'lam' in x), max(x['lam2_minus_ug'] for x in hyp if 'lam' in x))
print('errors', [x for x in hyp if 'error' in x][:3])
print('kinks', kinks)
print('nemoto frozen', {k: v for k, v in res['nemoto_frozen_state'].items() if k != 'profile'})
print('nemoto steady', res['nemoto_steady'])
try:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig, ax = plt.subplots(1, 3, figsize=(13, 3.8))
    s = [x['s'] for x in loc]
    ax[0].plot(s, [x['C0'] for x in loc], color='#2a78d6', lw=2, label='C0 local'); ax[0].axhline(c0m, color='#2a78d6', lw=1, ls='--')
    ax[0].plot(s, [x['Vgj'] for x in loc], color='#eb6834', lw=2, label='Vgj local (m/s)'); ax[0].axhline(vm, color='#eb6834', lw=1, ls='--')
    ax[0].set_title('coeficientes no riser em t = %.2f s (tracejado: média)' % float(tlast), fontsize=9); ax[0].legend(fontsize=8, frameon=False)
    ax[1].plot(s, [x['ul'] for x in loc], color='#2a78d6', lw=2, label='u_l, Chexal local'); ax[1].plot(s, [x['ul_avg'] for x in loc], color='#eb6834', lw=2, label='u_l, coeficientes médios')
    ax[1].axhline(0, color='#52514e', lw=1); ax[1].set_title('velocidade do líquido recuperada do mesmo estado', fontsize=9); ax[1].legend(fontsize=8, frameon=False)
    ax[2].plot([x['s'] for x in pl], [x['alpha'] for x in pl], color='#2a78d6', lw=2, label='local'); ax[2].plot([x['s'] for x in pa], [x['alpha'] for x in pa], color='#eb6834', lw=2, ls='--', label='coeficientes médios')
    ax[2].set_title('α no estado estacionário do riser (SS1)', fontsize=9); ax[2].legend(fontsize=8, frameon=False)
    for b in ax: b.set_xlabel('posição no riser (m)' if b is ax[2] else 'posição s (m)'); b.grid(alpha=.25)
    fig.tight_layout(); fig.savefig(png, dpi=130)
except Exception as e:      # noqa
    print('plot skipped', e)
