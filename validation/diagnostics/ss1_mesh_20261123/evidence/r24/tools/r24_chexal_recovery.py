"""Round 24 (P4.1): conservative recovery of the riser closure in the inclined countercurrent critical state.

State: fixture 1071 (cell 94 of r14/runs/A14_C2_CPL_N51, 64.494 s), air-water, D = 52.54 mm, 16.85 deg from the
vertical, alpha = 0.4296, j = 0.445 m/s, liquid velocity -> 0 (reversal). For a closure u_g = C0 j + Vgj the
conservative recovery solves, at fixed alpha and phase densities, U3 = rho_l j_l + rho_g j_g(j_l) for j_l, with
j_g(j_l) the root of j_g = alpha (C0 (j_l + j_g) + Vgj). It is a function iff U3(j_l) is strictly monotone; its slope
dU3/dj_l (= H'(j) of the prompt written in j_l) must not vanish; the kinematic void-wave speed
c_k = d j_g / d alpha at fixed j (a characteristic speed of the drift-flux system) must stay finite.
Closures: Chexal-Lellouche 1992 along the code path of the EPRI-PCLV listing (Nemoto 2008, App. C, 'pclv': the
article refuses inclined countercurrent, p.262); Bendiksen in the form of BBN (2010) Eqs. 32-36 (PRIMS-F
closure_riser = 2); Montgomery (2002) p.151 form (PRIMS-F id 4). Also the Wallis CCFL margin of the state.
usage: r24_chexal_recovery.py CHEXAL_REF_DIR OUT_DIR
"""
import json, math, os, sys
sys.path.insert(0, sys.argv[1])
import mpmath as mp
from chexal_ref import paper_eval, Domain
mp.mp.dps = 30
out = sys.argv[2]; os.makedirs(out, exist_ok=True)
PR = dict(d=mp.mpf('0.05254'), g=mp.mpf('9.81'), mul=mp.mpf('0.89e-3'), mug=mp.mpf('1.85e-5'), sigma=mp.mpf('0.0728'))
CELL = dict(alpha='0.42955114982630699', theta_h='1.2766509426823902', rl='997.10355196950070', rg='1.8826835227437966',
            ul='1.1291449246404959e-08', ug='1.0363969912409341')
A0 = mp.mpf(CELL['alpha']); RL = mp.mpf(CELL['rl']); RG = mp.mpf(CELL['rg']); TH = mp.mpf(CELL['theta_h'])
THV = 90 - TH * 180 / mp.pi
VREF = mp.sqrt(PR['g'] * PR['d'])


def chexal(a, jl, jg):
    return paper_eval(a, jl, jg, THV, RL, RG, PR['d'], PR['g'], PR['mul'], PR['mug'], PR['sigma'], policy='pclv', mp=True)


def bendiksen(a, jl, jg):
    j = jl + jg
    if abs(j) / VREF < 3.5:
        return mp.mpf('1.05') + mp.mpf('0.15') * mp.sin(TH), VREF * (mp.mpf('0.35') * mp.sin(TH) + mp.mpf('0.54') * mp.cos(TH))
    return mp.mpf('1.2'), mp.mpf('0.35') * VREF * mp.sin(TH)


def montgomery(a, jl, jg):
    c = mp.mpf('1.05') + mp.mpf('0.15') * mp.sin(TH) ** 2 if abs(jl) / VREF < 3.5 else mp.mpf('1.2')
    return c, VREF * (mp.mpf('0.35') * mp.sin(TH) + mp.mpf('0.54') * mp.cos(TH))


CL = {'chexal_pclv': chexal, 'bendiksen_BBN2010': bendiksen, 'montgomery_2002': montgomery}


def jg_of(cl, a, jl, guess):
    f = lambda x: x - a * (cl(a, jl, x)[0] * (jl + x) + cl(a, jl, x)[1])
    return mp.findroot(f, guess, tol=mp.mpf(10) ** -26)


def jg_of_j(cl, a, j, guess):
    """j_g at fixed total flux j (for the kinematic wave speed)"""
    f = lambda x: x - a * (cl(a, j - x, x)[0] * j + cl(a, j - x, x)[1])
    return mp.findroot(f, guess, tol=mp.mpf(10) ** -26)


JL = sorted(set([-mp.mpf(10) ** e for e in range(-30, 0)] + [mp.mpf(10) ** e for e in range(-30, 0)] + [mp.mpf(0)]
                + [mp.mpf(s) * mp.mpf(10) ** e for e in (-4, -3, -2) for s in (-5, -2, 2, 5)]))
jl0 = (1 - A0) * mp.mpf(CELL['ul']); jg0 = A0 * mp.mpf(CELL['ug']); U3fix = RL * jl0 + RG * jg0
res = dict(state=dict(alpha=float(A0), theta_from_vertical_deg=float(THV), rho_l=float(RL), rho_g=float(RG), jl=float(jl0),
                      jg=float(jg0), j=float(jl0 + jg0), U3_SI=float(U3fix)), closures={})
for name, cl in CL.items():
    rows = []; guess = jg0
    for jl in JL:
        try:
            jg = jg_of(cl, A0, jl, guess); guess = jg
            u3 = RL * jl + RG * jg
            # kinematic void-wave speed at fixed j: d jg / d alpha (central, 30 digits)
            h = mp.mpf(10) ** -12
            ck = (jg_of_j(cl, A0 + h, jl + jg, jg) - jg_of_j(cl, A0 - h, jl + jg, jg)) / (2 * h)
            rows.append(dict(jl=float(jl), jg=float(jg), U3=float(u3), ck=float(ck), ok=True))
        except (Domain, ZeroDivisionError, ValueError) as e:
            rows.append(dict(jl=float(jl), ok=False, error=str(e)[:80]))
    good = [r for r in rows if r['ok']]
    # monotonicity of U3(jl) and the number of roots of U3(jl) = U3fix (sign changes of U3 - U3fix)
    slopes = [(good[i + 1]['U3'] - good[i]['U3']) / (good[i + 1]['jl'] - good[i]['jl']) for i in range(len(good) - 1)
              if good[i + 1]['jl'] != good[i]['jl']]
    sgn = [1 if (r['U3'] - float(U3fix)) > 0 else -1 for r in good]
    roots = sum(1 for i in range(len(sgn) - 1) if sgn[i] != sgn[i + 1])
    res['closures'][name] = dict(points=len(rows), evaluable=len(good), refused=[r['jl'] for r in rows if not r['ok']][:6],
                                 slope_min=min(slopes) if slopes else None, slope_max=max(slopes) if slopes else None,
                                 slope_sign_changes=sum(1 for i in range(len(slopes) - 1) if slopes[i] * slopes[i + 1] < 0),
                                 roots_at_fixture_U3=roots, ck_min=min(r['ck'] for r in good) if good else None,
                                 ck_max=max(r['ck'] for r in good) if good else None, rows=rows)
    print('%-18s evaluable %d/%d  dU3/djl in [%.4g, %.4g] sign changes %d  roots(U3fix) %d  c_k in [%.4g, %.4g]' % (
        name, len(good), len(rows), res['closures'][name]['slope_min'] or 0, res['closures'][name]['slope_max'] or 0,
        res['closures'][name]['slope_sign_changes'], roots, res['closures'][name]['ck_min'] or 0, res['closures'][name]['ck_max'] or 0))
# Wallis CCFL margin: sqrt(jg*) + m sqrt(jl*) = C, jk* = jk sqrt(rho_k / (g D drho)); C = 0.7 ... 1.0, m = 1
gdd = PR['g'] * PR['d'] * (RL - RG)
jgs = float(jg0 * mp.sqrt(RG / gdd)); jls = float(abs(jl0) * mp.sqrt(RL / gdd))
res['wallis'] = dict(jg_star=jgs, jl_star=jls, lhs=math.sqrt(jgs) + math.sqrt(jls), C_range=[0.7, 1.0],
                     margin='state far below flooding' if math.sqrt(jgs) + math.sqrt(jls) < 0.7 else 'at or beyond flooding')
print('Wallis: sqrt(jg*) + sqrt(jl*) = %.4f (flooding at C = 0.7 ... 1.0)' % res['wallis']['lhs'])
json.dump(res, open(os.path.join(out, 'chexal_recovery.json'), 'w'), indent=1)
try:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig, ax = plt.subplots(1, 2, figsize=(11, 4.2))
    for k, (name, c) in enumerate(res['closures'].items()):
        g = [r for r in c['rows'] if r['ok']]
        x = [r['jl'] for r in g]; y = [r['U3'] - float(U3fix) for r in g]
        ax[0].plot([math.copysign(math.log10(abs(v)) + 31, v) if v != 0 else 0 for v in x], y, marker='o', ms=3, lw=1.5, label=name)
        ax[1].plot([math.copysign(math.log10(abs(v)) + 31, v) if v != 0 else 0 for v in x], [r['ck'] for r in g], marker='o', ms=3, lw=1.5, label=name)
    for a_ in ax:
        a_.axvline(0, color='0.6', lw=0.8); a_.grid(alpha=0.3); a_.set_xlabel('sign(j_l) (log10|j_l| + 31)   [j_l in m/s]')
    ax[0].axhline(0, color='0.6', lw=0.8); ax[0].set_yscale('symlog', linthresh=1e-9); ax[0].set_ylabel('U3(j_l) - U3 of the fixture (kg/m2 s), symlog'); ax[0].legend(fontsize=8)
    ax[1].set_ylabel('void-wave speed d j_g / d alpha at fixed j (m/s)'); ax[1].set_yscale('symlog', linthresh=1)
    fig.suptitle('Riser closure through liquid reversal, inclined countercurrent state (16.85 deg from vertical, alpha 0.43)', fontsize=9)
    fig.tight_layout(); fig.savefig(os.path.join(out, 'chexal_recovery.png'), dpi=130)
except Exception as e:
    print('figure skipped', e)
