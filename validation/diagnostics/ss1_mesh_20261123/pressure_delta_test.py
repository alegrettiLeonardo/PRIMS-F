#!/usr/bin/env python3
"""Round 12 P0.4: error of the recovered pressure, U1 as one double versus U1 = hi + lo.

Usage: pressure_delta_test.py DRIVER OUT.json
True liquid masses U1 (40 digits) around near-liquid SS1 states are split into hi = fl(U1) and
lo = fl(U1 - hi). Reference: the same quadratic p(U1, U2) at 60 digits with the solver's
constants taken as doubles. Errors in units of the non-dimensional pressure and in Pa.
"""
import json, random, subprocess, sys
import mpmath as mp

mp.mp.dps = 60
OMEGA_P = 101325.0
CG, CL, R0, P0 = 34.02499081557554, 148.60114400333754, 1.0, 1.0   # nCg, nCl, nrho_l0, nP_l0 (SS1 scales)


def pref(u1, u2):
    cg, cl, r0, p0 = (mp.mpf(v) for v in (CG, CL, R0, P0))
    # a = rho_l0 - P_l0/Cl^2 is a CONSTANT of the EOS that the solver holds as one double (the
    # same value in every evaluation); the reference uses that double, so the comparison
    # measures the state-dependent error (the noise), not a common constant offset of ~1e-12.
    a = mp.mpf(R0 - P0 / (CL * CL)); q = u2 * (cg / cl) ** 2; b = a - u1 - q
    y = (-b + mp.sqrt(b * b + 4 * a * q)) / 2
    return y * cl * cl


def main():
    drv, out = sys.argv[1], sys.argv[2]
    random.seed(12)
    cases, lines = [], []
    for u2 in (0.0, 2.7e-22, 1e-12, 1e-6, 1.5e-3):
        for _ in range(200):
            base = mp.mpf('1.00009') if u2 < 1e-4 else mp.mpf('0.44')
            u1 = base + mp.mpf(random.uniform(-1, 1)) * mp.mpf('1e-5') + mp.mpf(random.uniform(-1, 1)) * mp.mpf('1e-17')
            hi = float(u1); lo = float(u1 - mp.mpf(hi))
            cases.append((u1, mp.mpf(u2), hi, lo))
            lines.append('%r %r %r %r %r %r %r' % (hi, lo, u2, CG, CL, R0, P0))
    r = subprocess.run([drv], input='\n'.join(lines) + '\n', stdout=subprocess.PIPE, text=True, check=True)
    res = {}
    for (u1, u2, hi, lo), line in zip(cases, r.stdout.strip().split('\n')):
        pd, pl = (mp.mpf(v) for v in line.split())
        ref = pref(u1, u2)
        k = '%g' % float(u2)
        e = res.setdefault(k, dict(double=[], delta=[], ulp_p=float(mp.mpf(2) ** -52 * ref)))
        e['double'].append(float(abs(pd - ref))); e['delta'].append(float(abs(pl - ref)))
    summ = {}
    for k, e in res.items():
        summ[k] = dict(max_err_double=max(e['double']), max_err_delta=max(e['delta']), ulp_p=e['ulp_p'],
                       max_err_double_Pa=max(e['double']) * OMEGA_P, max_err_delta_Pa=max(e['delta']) * OMEGA_P)
        print('U2=%-8s max |dp| DOUBLE %.3e (%.2e Pa)  DELTA %.3e (%.2e Pa)  ulp(p) %.1e  gain %.0fx' % (
            k, summ[k]['max_err_double'], summ[k]['max_err_double_Pa'], summ[k]['max_err_delta'], summ[k]['max_err_delta_Pa'],
            e['ulp_p'], summ[k]['max_err_double'] / max(summ[k]['max_err_delta'], 1e-300)))
    json.dump(summ, open(out, 'w'), indent=1)


if __name__ == '__main__':
    main()
