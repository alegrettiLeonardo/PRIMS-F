#!/usr/bin/env python3
"""Round 15 P0.2/P0.4: the Chexal-Lellouche (1992) closure across liquid reversal and its
conservative recovery, 30 digits. Usage: chexal_reversal.py PROBE OUT.json OUT.png [REFDIR]

State of the fixture: cell 94 of r14/runs/A14_C2_CPL_N51 (last accepted state, 64.494 s).
'paper' = the 1992 text (inclined countercurrent refused); 'pclv' = code path of the listing in
Nemoto (2008) App. C, which evaluates it without a guard -- NOT a published extension.
"""
import sys, json, subprocess
sys.path.insert(0, sys.argv[4] if len(sys.argv) > 4 else '.')
import mpmath as mp
from chexal_ref import paper_eval, Domain
mp.mp.dps = 30
probe, out, png = sys.argv[1:4]
PR = dict(d='0.05254', g='9.81', mul='0.89e-3', mug='1.85e-5', sigma='0.0728')
PRf = {k: float(v) for k, v in PR.items()}
SC = 997.05 * 0.53                      # omega_rho * omega_u: SI momentum per unit nd U3
CELL = dict(alpha='0.42955114982630699', theta_h='1.2766509426823902', rl='997.10355196950070', rg='1.8826835227437966',
            ul='1.1291449246404959e-08', ug='1.0363969912409341', U3_old_nd='1.5860938149054001e-03', U3_trial_nd='1.5860816496037426e-03')
a = mp.mpf(CELL['alpha']); rl = mp.mpf(CELL['rl']); rg = mp.mpf(CELL['rg'])
thv = 90 - mp.mpf(CELL['theta_h']) * 180 / mp.pi          # degrees from the vertical


def coef(al, jl, jg, th, policy, detail=False):
    return paper_eval(al, jl, jg, th, rl, rg, mp.mpf(PR['d']), mp.mpf(PR['g']), mp.mpf(PR['mul']), mp.mpf(PR['mug']),
                      mp.mpf(PR['sigma']), policy=policy, mp=True, detail=detail)


def jg_of_jl(al, jl, th, policy, guess):
    """Root of jg = alpha (C0 (jl+jg) + Vgj) at fixed alpha and jl (jg > 0)."""
    def g(x):
        c0, v = coef(al, jl, x, th, policy)
        return x - al * (c0 * (jl + x) + v)
    return mp.findroot(g, guess, tol=mp.mpf(10) ** -26)


res = dict(cell=CELL, theta_from_vertical_deg=float(thv), properties=PR)
# 1. the accepted state satisfies the closure
jl0 = (1 - a) * mp.mpf(CELL['ul']); jg0 = a * mp.mpf(CELL['ug'])
c0, v = coef(a, jl0, jg0, thv, 'paper')
res['accepted_state'] = dict(jl=float(jl0), jg=float(jg0), C0=float(c0), Vgj=float(v), closure_residual_m_s=float(a * (c0 * (jl0 + jg0) + v) - jg0),
                             U3_SI=float(rl * jl0 + rg * jg0), U3_nd=float((rl * jl0 + rg * jg0) / SC))
# 2. sweep through jl = 0 (both orientations)
JLP = [mp.mpf(10) ** e for e in (-1, -2, -3, -4, -6, -8, -12)]
JLN = [-mp.mpf(10) ** e for e in (-30, -20, -15, -12, -10, -8, -7, -6, -5, -4, -3, -2, -1)]
sweeps = {}
for name, th, pol in (('fixture_inclined', thv, 'pclv'), ('vertical', mp.mpf(0), 'paper')):
    rows = []; guess = jg0
    for jl in sorted(JLP + [mp.mpf(0)], reverse=True) + JLN:
        try:
            jg = jg_of_jl(a, jl, th, pol, guess)
        except Exception as e:                                   # noqa
            rows.append(dict(jl=float(jl), error=str(e)[:60])); continue
        guess = jg
        dd = coef(a, jl, jg, th, pol, detail=True)
        U3 = rl * jl + rg * jg
        rows.append(dict(jl=float(jl), jg=float(jg), j=float(jl + jg), C0=float(dd['c0']), Vgj=float(dd['vgj']), C3=float(dd['vert']['c3']),
                         Ref=float(dd['vert']['ref']), ul=float(jl / (1 - a)), ug=float(jg / a), U3_SI=float(U3), U3_nd=float(U3 / SC),
                         refused_by_1992_text=bool(jl < 0 and th != 0)))
    sweeps[name] = rows
res['sweeps'] = sweeps
r = sweeps['fixture_inclined']
u0 = [x for x in r if x.get('jl') == 0.0][0]; um = [x for x in r if x.get('jl') == -1e-4][0]; ul_ = [x for x in r if x.get('jl') == -1e-30][0]
res['reversal'] = dict(U3_nd_at_jl0=u0['U3_nd'], U3_nd_at_jl_minus_1e4=um['U3_nd'], band_width_nd=u0['U3_nd'] - um['U3_nd'],
                       band_fraction_of_U3=(u0['U3_nd'] - um['U3_nd']) / u0['U3_nd'], C3_at_0=u0['C3'], C3_at_minus_1e30=ul_['C3'],
                       C3_at_minus_1e4=um['C3'], Vgj_at_0=u0['Vgj'], Vgj_at_minus_1e4=um['Vgj'],
                       trial_U3_nd=float(CELL['U3_trial_nd']), trial_minus_reversal_nd=float(mp.mpf(CELL['U3_trial_nd']) - mp.mpf(u0['U3_nd'])))
# 3. dU3/djl in the layer (conditioning of the recovery under the 'pclv' continuation)
cond = []
for e in (-12, -8, -6, -4, -2):
    jl = -mp.mpf(10) ** e
    f = lambda x: rl * x + rg * jg_of_jl(a, x, thv, 'pclv', jg0)       # noqa
    d = mp.diff(f, jl, h=abs(jl) * mp.mpf('1e-6'))
    cond.append(dict(jl=float(jl), dU3_djl=float(d), djl_dU3_times_rhol=float(rl / d)))
res['layer_conditioning'] = cond
# 4. the solver's recovery (module_chexal_1992) around the reversal: status versus U3
req = []; grid = []
for k in range(-6, 7):
    u3 = mp.mpf(u0['U3_nd']) * (1 + mp.mpf(k) * mp.mpf('2e-6'))
    grid.append(float(u3)); req.append('R %r %r %r %r %r %r %r %r %r %r 0' % (float(a), float(rl), float(rg), float(u3 * SC), float(mp.mpf(CELL['theta_h'])),
                                                                             PRf['d'], PRf['g'], PRf['mul'], PRf['mug'], PRf['sigma']))
for u3 in (float(CELL['U3_old_nd']), float(CELL['U3_trial_nd']), um['U3_nd'], 0.5 * u0['U3_nd'], 0.0, -1e-3, -1e-1):
    grid.append(u3); req.append('R %r %r %r %r %r %r %r %r %r %r 0' % (float(a), float(rl), float(rg), u3 * SC, float(mp.mpf(CELL['theta_h'])),
                                                                         PRf['d'], PRf['g'], PRf['mul'], PRf['mug'], PRf['sigma']))
o = subprocess.run([probe], input='\n'.join(req) + '\n', capture_output=True, text=True, check=True).stdout.split('\n')
res['solver_recovery'] = [dict(U3_nd=g, ul=float(l.split()[0]), ug=float(l.split()[1]), status=int(l.split()[2])) for g, l in zip(grid, o)]
json.dump(res, open(out, 'w'), indent=1)
print(json.dumps(res['accepted_state'])); print(json.dumps(res['reversal']))
for x in r: print({k: (('%.6g' % v) if isinstance(v, float) else v) for k, v in x.items() if k in ('jl', 'jg', 'C3', 'Vgj', 'C0', 'U3_nd', 'ug')})
print('vertical:'); [print({k: ('%.6g' % v) for k, v in x.items() if k in ('jl', 'jg', 'C3', 'Vgj', 'U3_nd')}) for x in sweeps['vertical'] if x.get('jl') in (1e-4, 0.0, -1e-30, -1e-8, -1e-4, -1e-2)]
for x in cond: print(x)
for x in res['solver_recovery']: print({k: (('%.10g' % v) if isinstance(v, float) else v) for k, v in x.items()})
try:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig, ax = plt.subplots(1, 3, figsize=(13, 3.8))
    for name, lab, col in (('fixture_inclined', 'célula 94 (16,9° da vertical), continuação PCLV', '#2a78d6'), ('vertical', 'tubo vertical (ramo publicado)', '#eb6834')):
        rr = [x for x in sweeps[name] if 'C3' in x and x['jl'] < 0]
        ax[0].semilogx([-x['jl'] for x in rr], [x['C3'] for x in rr], 'o-', color=col, lw=2, ms=4, label=lab)
        ax[1].semilogx([-x['jl'] for x in rr], [x['ug'] for x in rr], 'o-', color=col, lw=2, ms=4)
        ax[2].semilogx([-x['jl'] for x in rr], [x['U3_nd'] * 1e3 for x in rr], 'o-', color=col, lw=2, ms=4)
    ax[0].axhline(u0['C3'], color='#52514e', lw=1, ls='--'); ax[0].text(1e-28, u0['C3'] + 0.03, 'C3 em j_l = 0 (Eq. 3-34)', fontsize=8, color='#52514e')
    ax[1].axhline(u0['ug'], color='#52514e', lw=1, ls='--'); ax[2].axhline(u0['U3_nd'] * 1e3, color='#52514e', lw=1, ls='--')
    ax[2].text(1e-28, u0['U3_nd'] * 1e3 + 0.02, 'U3 em j_l = 0', fontsize=8, color='#52514e')
    for b, t in zip(ax, ('C3 (Eqs. 3-35 a 3-37)', 'u_g (m/s)', 'U3 adimensional (×10⁻³)')):
        b.set_xlabel('−j_l (m/s), líquido descendo'); b.set_title(t, fontsize=10); b.grid(alpha=.25); b.invert_xaxis()
    ax[0].legend(fontsize=7, frameon=False, loc='lower left')
    fig.suptitle('Chexal 1992 na reversão do líquido, α = 0,4296: a transição de C3 ocupa |j_l| < 1e-4 m/s', fontsize=10)
    fig.tight_layout(); fig.savefig(png, dpi=130)
except Exception as e:                                           # noqa
    print('plot skipped', e)
