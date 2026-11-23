#!/usr/bin/env python3
"""Round 9 (P0.1): Chexal (as implemented) in the limit alpha -> 0+, checked independently.

Usage: chexal_asymptotic_check.py SCAN.csv OUT.json [LABEL_PREFIX]

SCAN.csv from chexal_alpha_scan.f90. For each sample (alpha, SI properties, jl, jg, theta):
 * C0, Vgj at 60 digits with the INDEPENDENT transcription of Eqs. 3-4..3-34
   (scripts/generate_chexal_reference.py: coeff), blended as the solver does for an
   inclined upward cocurrent pair (Eq. 3-2/3-21: fr = (90 - theta_deg)/90 on the vertical
   component, 1 - fr on the horizontal one with Eq. 3-18/3-19);
 * the residual f(alpha) = alpha (C0 (jl+jg) + Vgj) - jg with x = (alpha, rho_l, rho_g, u_l, u_g)
   held as in chexal_derivatives_si (jl = (1-alpha) u_l, jg = alpha u_g), its exact
   alpha-derivative (mpmath diff at 60 digits) versus the solver's dfda (when status 0);
 * fitted exponents: C0 ~ a^q0, (u_g - Vgj0) ~ a^q1, (phi - phi0) ~ a^q2 (log-log slopes);
 * failure rate of the solver's derivative-consistency test (status != 0) per decade.
"""
import csv, json, math, os, sys
import mpmath as mp
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '../../../scripts'))
from generate_chexal_reference import coeff  # independent transcription (round 2)

mp.mp.dps = 60
OMEGA_U = mp.mpf('0.53')


def blended(a, jl, jg, theta, props):
    # PRIMS-F theta is the inclination from the HORIZONTAL; Chexal's source angle
    # (module_chexal_1992.source_coordinates) is the deviation from the VERTICAL.
    th = 90 - mp.degrees(abs(theta))
    cv, vv = coeff(a, jl, jg, props, horizontal=False)
    ch, vh = coeff(a, abs(jl), abs(jg), props, horizontal=True)
    fr = (90 - th) / 90
    return fr * cv + (1 - fr) * ch, fr * vv + (1 - fr) * vh


def main():
    scan, out = sys.argv[1], sys.argv[2]
    pref = sys.argv[3] if len(sys.argv) > 3 else ''
    rows = [r for r in csv.DictReader(open(scan)) if r['label'].startswith(pref)]
    m = mp.mpf
    res = dict(samples=[], fail_by_decade={}, fits={})
    base = [r for r in rows if r['label'] == rows[0]['label']]
    for r in base:
        if r['status_flux'].strip() != '0':
            continue
        a = m(r['alpha']); th = m(r['theta'])
        props = dict(rl=m(r['rhol_SI']), rg=m(r['rhog_SI']), d=m('0.05254'), g=m('9.81'), ml=m('0.89e-3'),
                     mg=m('1.85e-5'), sigma=m('0.0728'))
        jl, jg = m(r['jl_SI']), m(r['jg_SI'])
        c0, v = blended(a, jl, jg, th, props)
        ul, ug = jl / (1 - a), jg / a
        def f(al):
            c, vv = blended(al, (1 - al) * ul, al * ug, th, props)
            return al * (c * ((1 - al) * ul + al * ug) + vv) - al * ug
        dfda = mp.diff(f, a)
        e = dict(alpha=float(a), C0_mp=float(c0), Vgj_mp=float(v),
                 C0_rel_err=float(abs(m(r['C0']) - c0) / abs(c0)), Vgj_rel_err=float(abs(m(r['Vgj_m_s']) - v) / abs(v)),
                 dfda_mp_SI=float(dfda), status_deriv=int(r['status_deriv']))
        if r['status_deriv'].strip() == '0':
            e['dfda_solver_SI'] = float(m(r['dfda']) * OMEGA_U)
            e['dfda_rel_err'] = float(abs(m(r['dfda']) * OMEGA_U - dfda) / max(abs(dfda), m('1e-30')))
        e['ug_minus_Vgj0'] = None
        e['phi_p'] = float(r['phi_p']); e['ug_nd'] = float(r['ug'])
        res['samples'].append(e)
    s = res['samples']
    vg0 = s[0]['Vgj_mp']; phi0 = s[0]['phi_p']; ug0 = s[0]['ug_nd']
    def slope(xs, ys):
        pts = [(math.log10(x), math.log10(abs(y))) for x, y in zip(xs, ys) if y and abs(y) > 0]
        n = len(pts); mx = sum(p[0] for p in pts) / n; my = sum(p[1] for p in pts) / n
        return sum((p[0] - mx) * (p[1] - my) for p in pts) / sum((p[0] - mx) ** 2 for p in pts)
    sel = [e for e in s if 1e-14 <= e['alpha'] <= 1e-6]
    res['fits'] = dict(C0_exponent=slope([e['alpha'] for e in sel], [e['C0_mp'] for e in sel]),
                       ug_minus_ug0_exponent=slope([e['alpha'] for e in sel], [e['ug_nd'] - ug0 for e in sel]),
                       phi_minus_phi0_exponent=slope([e['alpha'] for e in sel], [e['phi_p'] - phi0 for e in sel]),
                       Vgj0_mp_m_s=vg0, phi0=phi0, ug0_nd=ug0,
                       max_C0_rel_err=max(e['C0_rel_err'] for e in s), max_Vgj_rel_err=max(e['Vgj_rel_err'] for e in s),
                       max_dfda_rel_err_where_ok=max((e.get('dfda_rel_err', 0) for e in s), default=None))
    # failure rate per decade over all (jittered) labels
    by = {}
    for r in rows:
        d = math.floor(math.log10(float(r['alpha'])) + 1e-9)
        b = by.setdefault(d, [0, 0, 0])
        b[0] += 1; b[1] += int(r['status_deriv'].strip() not in ('0', '-1')); b[2] += int(r['status_jac'].strip() != '0')
    res['fail_by_decade'] = {str(k): dict(n=v[0], deriv_fail=v[1], point_state_jac_fail=v[2]) for k, v in sorted(by.items())}
    json.dump(res, open(out, 'w'), indent=1)
    print(json.dumps(res['fits'], indent=1))
    for k, v in sorted(by.items()):
        print('decade 1e%+d: n=%4d  derivative-test failures=%4d  point_state(jac) failures=%4d' % (k, *v))
    for e in s[::4]:
        print('a=%.1e  C0 relerr=%.1e  Vgj relerr=%.1e  dfda_mp=%+.6e  solver=%s' % (
            e['alpha'], e['C0_rel_err'], e['Vgj_rel_err'], e['dfda_mp_SI'],
            ('%+.6e (rel %.1e)' % (e['dfda_solver_SI'], e['dfda_rel_err'])) if 'dfda_solver_SI' in e else 'status %d' % e['status_deriv']))


if __name__ == '__main__':
    main()
