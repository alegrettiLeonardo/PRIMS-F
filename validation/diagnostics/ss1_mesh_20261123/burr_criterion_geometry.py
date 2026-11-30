#!/usr/bin/env python3
"""Round 16 P0.1/P0.2: stratified-section geometry and the stratified -> non-stratified criterion.

Independent of the solver. Usage: burr_criterion_geometry.py OUT.json [OUT.png]

Geometry (circular section, flat interface; gamma = S_l/(pi D) = wetted fraction of the wall,
phi = pi*gamma = half-angle of the LIQUID segment seen from the axis):
    alpha(gamma) = 1 - gamma + sin(2 pi gamma)/(2 pi)        gas area fraction
    h_L/D        = (1 - cos(pi gamma))/2
    S_l = pi D gamma,  S_g = pi D (1 - gamma),  S_i = D sin(pi gamma) = dA_l/dh_L
    d alpha/d gamma = -(1 - cos(2 pi gamma)) = -2 sin^2(pi gamma)
The LaTeX version of Burr's text (sha256 c7a03883..., 2025-02-05) prints
    alpha = 1 - gamma + sin(pi gamma)/(2 pi)                 [argument pi*gamma: erratum]
which is checked here against direct integration of the segment area.

Criterion, three variants found in the sources (all with headroom (1 - h_L/D) outside the root):
    PRINTED  (Burr Eq.15 of the 15-page PDF, sha256 9f115779...; Eq.20 of the LaTeX version):
             u_crit = (1-h) sqrt[(rho_l-rho_g) g cos(theta) A alpha / (rho_l S_l)]
    BURR53   (Eqs.53-54 of the 15-page PDF, F with sqrt(rho_g/(rho_l-rho_g)) and S_l* = S_l/D):
             u_crit = (1-h) sqrt[(rho_l-rho_g) g cos(theta) A alpha / (rho_g S_l)]
    TD       (Taitel & Dukler 1976; 1977 report Eq.1 p.6 as recorded in docs/BURR15_SOURCES.md):
             u_crit = (1-h) sqrt[(rho_l-rho_g) g cos(theta) A alpha / (rho_g S_i)]
"""
import sys, json
import mpmath as mp
mp.mp.dps = 40
F = mp.mpf
out = sys.argv[1]; png = sys.argv[2] if len(sys.argv) > 2 else None


def alpha_of_gamma(g):
    return 1 - g + mp.sin(2 * mp.pi * g) / (2 * mp.pi)


def alpha_printed(g):
    return 1 - g + mp.sin(mp.pi * g) / (2 * mp.pi)


def alpha_by_integration(g):
    """Gas area fraction by quadrature of the chord width above the liquid level (D = 1)."""
    h = (1 - mp.cos(mp.pi * g)) / 2                       # liquid height / D
    width = lambda y: 2 * mp.sqrt(max(F(0), y * (1 - y)))  # chord at height y (0..1)
    return mp.quad(width, mp.linspace(h, 1, 9)) / (mp.pi / 4)


def gamma_of_alpha(a):
    """Inverse by bisection + Newton (monotone decreasing map)."""
    if a <= 0: return F(1)
    if a >= 1: return F(0)
    lo, hi = F(0), F(1)
    for _ in range(200):
        m = (lo + hi) / 2
        if alpha_of_gamma(m) > a: lo = m
        else: hi = m
    return (lo + hi) / 2


def crit(alpha, rl, rg, theta, D, g, form):
    gam = gamma_of_alpha(alpha)
    h = (1 - mp.cos(mp.pi * gam)) / 2
    A = mp.pi * D * D / 4
    Sl = mp.pi * D * gam; Si = D * mp.sin(mp.pi * gam)
    den = {'PRINTED': rl * Sl, 'BURR53': rg * Sl, 'TD': rg * Si}[form]
    return (1 - h) * mp.sqrt((rl - rg) * g * mp.cos(theta) * A * alpha / den), gam, h


res = {}
# ---- geometry against integration, erratum, derivative, inverse, conditioning
geo = []; worst = F(0); worst_pr = F(0)
for k in range(1, 40):
    g = F(k) / 40
    a = alpha_of_gamma(g); ai = alpha_by_integration(g); ap = alpha_printed(g)
    d_num = mp.diff(alpha_of_gamma, g); d_formula = -2 * mp.sin(mp.pi * g) ** 2
    ginv = gamma_of_alpha(a)
    worst = max(worst, abs(a - ai)); worst_pr = max(worst_pr, abs(ap - ai))
    if k % 5 == 0:
        geo.append(dict(gamma=float(g), alpha=float(a), alpha_integration=float(ai), alpha_printed_latex=float(ap), hL_over_D=float((1 - mp.cos(mp.pi * g)) / 2),
                        Si_over_D=float(mp.sin(mp.pi * g)), dalpha_dgamma=float(d_formula), derivative_error=float(abs(d_num - d_formula)), inverse_error=float(abs(ginv - g))))
res['geometry'] = dict(max_abs_error_alpha_formula_vs_integration=float(worst), max_abs_error_printed_latex_formula=float(worst_pr), samples=geo)
# hydraulic diameters used by the stratified closure: D_l = 4 A_l/S_l, D_g = 4 A_g/(S_g + S_i)
hyd = []
for a in (F('0.05'), F('0.3'), F('0.559'), F('0.9')):
    gam = gamma_of_alpha(a); gi = mp.sin(mp.pi * gam) / mp.pi
    hyd.append(dict(alpha=float(a), gamma=float(gam), Dl_over_D=float((1 - a) / gam), Dg_over_D=float(a / (1 - gam + gi)), gamma_i=float(gi)))
res['hydraulic_diameters'] = hyd
# single-phase limits and conditioning of the inverse: alpha ~ (2/3) pi^2 (1-gamma)^3 as gamma -> 1 (thin gas), 1 - alpha ~ (2/3) pi^2 gamma^3 as gamma -> 0
lim = []
for e in (3, 6, 9, 12, 15):
    a = F(10) ** -e
    gam = gamma_of_alpha(a)
    lim.append(dict(alpha=float(a), one_minus_gamma=float(1 - gam), asymptote=float((3 * a / (2 * mp.pi ** 2)) ** (F(1) / 3)),
                    dgamma_dalpha=float(-1 / (2 * mp.sin(mp.pi * gam) ** 2)), relative_condition=float(a / (2 * mp.sin(mp.pi * gam) ** 2) / (1 - gam))))
res['thin_gas_limit'] = lim
# ---- criterion: dimensional vs nondimensional (same variant), and the three variants at the round 15 state
D, g, th = F('0.05254'), F('9.81'), mp.radians(F(-2))
rl, rg = F('997.1'), F('2.2e5') / F(343) ** 2
wu, wr = F('0.53'), F('997.05')
state = []
for a in (F('0.0746'), F('0.2431'), F('0.559')):
    row = dict(alpha=float(a))
    for form in ('PRINTED', 'BURR53', 'TD'):
        u, gam, h = crit(a, rl, rg, th, D, g, form)
        row[form] = float(u)
    # nondimensional PRINTED form as written in the request: sqrt(gD)/(2 w_u) (1-h*) sqrt[(rl*-rg*)/rl* * alpha cos(theta)/gamma]
    u, gam, h = crit(a, rl, rg, th, D, g, 'PRINTED')
    nd = mp.sqrt(g * D) / (2 * wu) * (1 - h) * mp.sqrt((rl / wr - rg / wr) / (rl / wr) * a * mp.cos(th) / gam)
    row['PRINTED_nondim_times_wu'] = float(nd * wu); row['dim_vs_nondim_rel_diff'] = float(abs(nd * wu - u) / u)
    row['gamma'] = float(gam); row['hL_over_D'] = float(h)
    row['ratio_BURR53_over_PRINTED'] = row['BURR53'] / row['PRINTED']; row['sqrt_rhol_over_rhog'] = float(mp.sqrt(rl / rg))
    row['ratio_TD_over_BURR53'] = row['TD'] / row['BURR53']; row['sqrt_Sl_over_Si'] = float(mp.sqrt(mp.pi * gam / mp.sin(mp.pi * gam)))
    state.append(row)
res['criterion_states'] = state
json.dump(res, open(out, 'w'), indent=1)
print('alpha formula vs integration: %.2e | printed LaTeX formula error: %.3f' % (float(worst), float(worst_pr)))
for x in geo: print({k: ('%.6g' % v) for k, v in x.items()})
for x in lim: print({k: ('%.4g' % v) for k, v in x.items()})
for x in state: print({k: ('%.5g' % v) for k, v in x.items()})
if png:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    aa = [F(k) / 200 for k in range(1, 200)]
    fig, ax = plt.subplots(1, 2, figsize=(11, 3.8))
    for form, col, lab in (('PRINTED', '#2a78d6', 'Eq. 15 impressa (ρ_l, S_l)'), ('BURR53', '#eb6834', 'Eqs. 53–54 (ρ_g, S_l)'), ('TD', '#1baf8f', 'Taitel–Dukler (ρ_g, S_i)')):
        ax[0].semilogy([float(a) for a in aa], [float(crit(a, rl, rg, th, D, g, form)[0]) for a in aa], color=col, lw=2, label=lab)
    ax[0].set_xlabel('α (fração de gás)'); ax[0].set_ylabel('u_g crítico (m/s)'); ax[0].legend(fontsize=8, frameon=False); ax[0].grid(alpha=.25)
    gg = [F(k) / 200 for k in range(0, 201)]
    ax[1].plot([float(x) for x in gg], [float(alpha_of_gamma(x)) for x in gg], color='#2a78d6', lw=2, label='1 − γ + sen(2πγ)/2π (integração)')
    ax[1].plot([float(x) for x in gg], [float(alpha_printed(x)) for x in gg], color='#eb6834', lw=2, ls='--', label='1 − γ + sen(πγ)/2π (impressa)')
    ax[1].set_xlabel('γ = S_l/(πD)'); ax[1].set_ylabel('α'); ax[1].legend(fontsize=8, frameon=False); ax[1].grid(alpha=.25)
    fig.tight_layout(); fig.savefig(png, dpi=130)
