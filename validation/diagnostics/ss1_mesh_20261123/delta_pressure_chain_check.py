#!/usr/bin/env python3
"""Round 13 P0.1: what u1_storage='DELTA' and junction_seal_ijac_u2='PRESSURE' actually do,
checked against 60-digit references (mpmath). No solver is called.

A. DELTA is a compensated representation of the CONSERVED variable U1 = (1 - alpha) rho_l:
   U1 = hi + lo, |lo| <= ulp(hi)/2. It is not a change of unknown and it is not delta rho_l.
   A1  the update (hi, lo) <- (hi, lo) + dx as coded: s = fl(lo + dx) is ROUNDED (error
       <= ulp(s)/2, i.e. relative 1.1e-16 of the increment); the sum hi + s is then split
       without error (Knuth two-sum). Measured: error of the stored sum, in units of ulp(U1).
   A2  delta U1 = (1 - alpha) delta rho_l - rho_l delta alpha - delta rho_l delta alpha:
       equal to delta rho_l only when alpha -> 0 and delta alpha = 0.
   A3  recovered pressure p(U1, U2): b = ((a - hi) - lo) - q versus b = (a - hi) - q.
B. PRESSURE: chain rule of a flux F under the change of independent variables
   (U1, U2, U3) -> (p, U2, U3):
       dF/dU2|_(U1,U3) = dF/dU2|_(p,U3) + dF/dp|_(U2,U3) * dp/dU2|_(U1,U3)
   verified at 60 digits for F3 = U3^2/(U1 + U2) + pi_P p (homogeneous momentum flux), and the
   double-precision difference quotient with a RELATIVE step h = 1e-7 U2 versus the
   PRESSURE-scaled step h = 1e-7 p/|dp/dU2| (forward: U2 - h would be inadmissible).

Usage: delta_pressure_chain_check.py OUT.json
"""
import json
import random
import sys

import mpmath as mp

mp.mp.dps = 60
CG, CL, R0, P0 = 34.02499081557554, 148.60114400333754, 1.0, 1.0   # nCg, nCl, nrho_l0, nP_l0 (SS1 scales)
PI_P = 361.8
A_D = R0 - P0 / (CL * CL)                                          # the solver's double constant


def p_mp(u1, u2):
    cg, cl = mp.mpf(CG), mp.mpf(CL)
    a = mp.mpf(A_D); q = u2 * (cg / cl) ** 2; b = a - u1 - q
    return (-b + mp.sqrt(b * b + 4 * a * q)) / 2 * cl * cl


def p_double(hi, lo, u2, use_lo):
    q = u2 * (CG / CL) ** 2
    b = ((A_D - hi) - lo) - q if use_lo else A_D - hi - q
    return (-b + (b * b + 4 * A_D * q) ** 0.5) / 2 * CL * CL


def u1_of(p, u2):
    cg, cl = mp.mpf(CG), mp.mpf(CL)
    y = p / cl ** 2; q = u2 * (cg / cl) ** 2
    return (mp.mpf(A_D) + y) * (1 - q / y)


def two_sum_update(hi, lo, dx):
    s = lo + dx
    h = hi + s
    b = h - hi
    return h, (hi - (h - b)) + (s - b)


def part_a():
    random.seed(13)
    out = {}
    # A1: accumulated error of n updates, in ulp(U1)
    worst = 0.0; worst_norm = 0.0
    for _ in range(200):
        hi = 1.00009 + random.uniform(-1, 1) * 1e-5; lo = 0.0
        exact = mp.mpf(hi)
        for _ in range(500):
            dx = random.uniform(-1, 1) * 10.0 ** random.uniform(-19, -12)
            hi, lo = two_sum_update(hi, lo, dx)
            exact += mp.mpf(dx)
        ulp = 2.0 ** -52 * abs(hi)
        worst = max(worst, float(abs(mp.mpf(hi) + mp.mpf(lo) - exact)) / ulp)
        worst_norm = max(worst_norm, abs(lo) / ulp)
    out['A1_two_sum'] = {'updates_per_case': 500, 'cases': 200, 'max_error_in_ulp_U1': worst, 'max_abs_lo_in_ulp_U1': worst_norm,
                         'plain_double_error_bound_in_ulp_U1': 250.0}
    # A2: delta U1 versus delta rho_l
    rows = []
    for alpha, dal, drl in ((mp.mpf('1e-22'), mp.mpf(0), mp.mpf('1e-16')), (mp.mpf('1e-6'), mp.mpf('1e-16'), mp.mpf(0)),
                            (mp.mpf('0.01'), mp.mpf('1e-16'), mp.mpf('1e-16')), (mp.mpf('0.45'), mp.mpf('1e-12'), mp.mpf('1e-16'))):
        rl = mp.mpf('1.00009')
        du1 = (1 - alpha - dal) * (rl + drl) - (1 - alpha) * rl
        rows.append({'alpha': float(alpha), 'd_alpha': float(dal), 'd_rho_l': float(drl), 'd_U1': float(du1),
                     'd_U1_over_d_rho_l': float(du1 / drl) if drl != 0 else None})
    out['A2_dU1_vs_drho_l'] = rows
    # A3: pressure with and without the low word
    res = {}
    for u2 in (0.0, 2.7e-22, 1e-12, 1e-6, 1.5e-3):
        ed = el = 0.0
        for _ in range(300):
            base = mp.mpf('1.00009') if u2 < 1e-4 else mp.mpf('0.44')
            u1 = base + mp.mpf(random.uniform(-1, 1)) * mp.mpf('1e-5') + mp.mpf(random.uniform(-1, 1)) * mp.mpf('1e-17')
            hi = float(u1); lo = float(u1 - mp.mpf(hi))
            ref = p_mp(u1, mp.mpf(u2))
            ed = max(ed, float(abs(mp.mpf(p_double(hi, lo, u2, False)) - ref)))
            el = max(el, float(abs(mp.mpf(p_double(hi, lo, u2, True)) - ref)))
        res['%g' % u2] = {'max_err_double': ed, 'max_err_delta': el, 'gain': ed / max(el, 1e-300)}
    out['A3_pressure'] = res
    return out


def part_b():
    out = []
    u3 = mp.mpf('1.0e-3')

    def F(u1, u2):
        return u3 * u3 / (u1 + u2) + PI_P * p_mp(u1, u2)

    def Ft(p, u2):
        return u3 * u3 / (u1_of(p, u2) + u2) + PI_P * p

    for u1, u2 in ((mp.mpf('1.00009'), mp.mpf('2.7e-22')), (mp.mpf('1.00009'), mp.mpf('1e-12')), (mp.mpf('0.44'), mp.mpf('1.5e-3'))):
        p = p_mp(u1, u2)
        lhs = mp.diff(lambda x: F(u1, x), u2, h=u2 * mp.mpf('1e-20'))
        dF_dU2_p = mp.diff(lambda x: Ft(p, x), u2, h=u2 * mp.mpf('1e-20'))
        dF_dp = mp.diff(lambda x: Ft(x, u2), p, h=p * mp.mpf('1e-25'))
        dp_dU2 = mp.diff(lambda x: p_mp(u1, x), u2, h=u2 * mp.mpf('1e-20'))
        rhs = dF_dU2_p + dF_dp * dp_dU2
        # double-precision quotients of the same F (U1 as one double)
        hi = float(u1); x2 = float(u2); f3 = float(u3)

        def Fd(v2):
            return f3 * f3 / (hi + v2) + PI_P * p_double(hi, 0.0, v2, False)
        h_rel = 1e-7 * x2
        q_rel = (Fd(x2 + h_rel) - Fd(x2 - h_rel)) / (2 * h_rel)
        h_p = max(h_rel, 1e-7 * float(p) / abs(float(dp_dU2)))
        q_p = (Fd(x2 + h_p) - Fd(x2)) / h_p
        out.append({'U1': float(u1), 'U2': float(u2), 'p': float(p),
                    'dF_dU2_at_U1': float(lhs), 'term_dF_dU2_at_p': float(dF_dU2_p), 'term_dF_dp_times_dp_dU2': float(dF_dp * dp_dU2),
                    'chain_rule_identity_rel_error': float(abs(lhs - rhs) / abs(lhs)),
                    'dp_dU2_at_U1': float(dp_dU2), 'h_relative': h_rel, 'h_pressure': h_p,
                    'relative_step_pressure_change_over_ulp_p': float(abs(dp_dU2) * h_rel / (2.0 ** -52 * p)),
                    'quotient_relative_step_rel_error': float(abs(mp.mpf(q_rel) - lhs) / abs(lhs)),
                    'quotient_pressure_step_rel_error': float(abs(mp.mpf(q_p) - lhs) / abs(lhs))})
    return out


def main():
    res = {'A': part_a(), 'B': part_b()}
    a = res['A']
    print('A1 two-sum: stored sum error %.3f ulp(U1) after 500 updates (plain double: up to ~250 ulp); |lo| <= %.3f ulp' % (
        a['A1_two_sum']['max_error_in_ulp_U1'], a['A1_two_sum']['max_abs_lo_in_ulp_U1']))
    for r in a['A2_dU1_vs_drho_l']:
        print('A2 alpha %.1e d_alpha %.1e d_rho_l %.1e -> d_U1 %.6e (d_U1/d_rho_l = %s)' % (
            r['alpha'], r['d_alpha'], r['d_rho_l'], r['d_U1'], '%.6f' % r['d_U1_over_d_rho_l'] if r['d_U1_over_d_rho_l'] is not None else 'n/a'))
    for k, v in a['A3_pressure'].items():
        print('A3 U2=%-8s max |dp| DOUBLE %.3e DELTA %.3e gain %.0fx' % (k, v['max_err_double'], v['max_err_delta'], v['gain']))
    for r in res['B']:
        print('B  U2=%.1e: dF/dU2|U1 = %.6e = %.3e (at p) + %.6e (dF/dp dp/dU2); identity error %.1e' % (
            r['U2'], r['dF_dU2_at_U1'], r['term_dF_dU2_at_p'], r['term_dF_dp_times_dp_dU2'], r['chain_rule_identity_rel_error']))
        print('     relative step: dp = %.2e ulp(p) -> quotient error %.2e ; pressure step h = %.2e -> error %.2e' % (
            r['relative_step_pressure_change_over_ulp_p'], r['quotient_relative_step_rel_error'], r['h_pressure'], r['quotient_pressure_step_rel_error']))
    json.dump(res, open(sys.argv[1], 'w'), indent=1)


if __name__ == '__main__':
    main()
