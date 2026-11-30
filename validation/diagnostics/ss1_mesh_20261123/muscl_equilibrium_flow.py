#!/usr/bin/env python3
"""Round 13 P1.4 (ISOLATED prototype, no PRIMS-F code): (1) origin of the ~5e-7 stagnation of
the round-12 flow-equilibrium test; (2) a MUSCL reconstruction compatible with equilibria WITH
flow, gravity AND friction ('MEQ').

Model and catenary of muscl_flow_equilibrium.py:  rho_t + m_s = 0,
    m_t + (m^2/rho + c^2 rho)_s = -rho g z'(s) - k m|m|/rho.
Steady states: m = m0,  d rho/ds = f(rho, m0, s) = (-rho g z' - k m0|m0|/rho)/(c^2 - m0^2/rho^2).

(1) The round-12 reference was scipy's RK45 dense output. Its interpolant is 4th order with an
    error set by the STEP SIZE, not by rtol; the error measured there against it stops
    decreasing at the interpolation error. Here the same ODE is integrated with DOP853 and the
    two references are compared.

(2) MEQ = reconstruction of the DEVIATION from the local steady solution through each cell:
    - rho_eq_i(s): steady ODE through (s_i, rho_i) with m = m_i, one RK4 step to s_i +- h/2 and
      to s_i +- h;
    - deviations of the neighbours d_j = rho_j - rho_eq_i(s_j) (d_i = 0), limited slope
      sigma_i = lim(-d_{i-1}, d_{i+1}); face states rho_i^+- = rho_eq_i(s_i +- h/2) +- sigma_i/2;
      m is reconstructed with its own limited slope (m is constant at equilibrium);
    - momentum source of cell i: [F2(U_eq_i^+) - F2(U_eq_i^-)]/h, the flux difference of the
      local steady profile (dF/ds = S holds exactly along it), plus nothing else: gravity and
      friction are both inside the steady ODE.
    A steady state of the continuous problem is then preserved up to the error of the RK4
    half steps, O(h^5) per face, i.e. a residual O(h^4): two orders beyond the scheme.

Tests: T1 reference comparison; T2 residual of the exact steady state versus N (FO, MHR, MEQ);
T3 discrete steady state: L1 error against the exact one; T4 truncation order of MEQ on a
smooth NON-equilibrium state against the analytic operator; T5 conservation of mass in a
transient step; T6 limiter activity; T7 implicit Newton iterations.
Usage: muscl_equilibrium_flow.py OUT.json
"""
import json, math, os, sys
import numpy as np
from scipy.integrate import solve_ivp
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from muscl_prototype import limiter
import muscl_flow_equilibrium as r12

CA, S_END, C, G, K = r12.CA, r12.S_END, r12.C, r12.G, r12.K
dzds = r12.dzds


def fsteady(rho, m, s):
    return (-rho * G * dzds(s) - K * m * abs(m) / rho) / (C ** 2 - m ** 2 / rho ** 2)


def exact853(m0, s_lo, s_hi):
    rhs = lambda s, r: fsteady(r, m0, s)
    a = solve_ivp(rhs, (0.0, s_hi), [1.0], method='DOP853', rtol=1e-13, atol=1e-15, dense_output=True, max_step=S_END / 400)
    b = solve_ivp(rhs, (0.0, s_lo), [1.0], method='DOP853', rtol=1e-13, atol=1e-15, dense_output=True, max_step=S_END / 400)
    return lambda s: np.where(s >= 0, a.sol(np.maximum(s, 0))[0], b.sol(np.minimum(s, 0))[0])


def rk4(rho, m, s, h):
    k1 = fsteady(rho, m, s); k2 = fsteady(rho + 0.5 * h * k1, m, s + 0.5 * h)
    k3 = fsteady(rho + 0.5 * h * k2, m, s + 0.5 * h); k4 = fsteady(rho + h * k3, m, s + h)
    return rho + h * (k1 + 2 * k2 + 2 * k3 + k4) / 6


class MEQ(r12.FlowProblem):
    def __init__(self, n, m0, scheme, lim, rex):
        super().__init__(n, m0, 'MHR' if scheme == 'MEQ' else scheme, lim, 'centre')
        self.kind = scheme
        self.rex = rex
        self.ref = lambda sc: self.rex(sc)
        self.grho = (self.ref(self.gs[0]), self.ref(self.gs[1]))
        self.limited = 0.0

    def residual(self, U, Un, dt):
        if self.kind != 'MEQ':
            self._k = 0
            return super().residual(U, Un, dt)
        n, h = self.n, self.ds
        rp = np.concatenate([self.grho[0], U[0], self.grho[1]])
        mp = np.concatenate([np.full(2, self.m0), U[1], np.full(2, self.m0)])
        sp = np.concatenate([self.gs[0], self.s, self.gs[1]])
        if np.any(rp <= 0):
            return None
        j = np.arange(1, n + 3)                       # padded cells 1..n+2 (one ghost each side)
        r, m, s = rp[j], mp[j], sp[j]
        eq_p, eq_m = rk4(r, m, s, 0.5 * h), rk4(r, m, s, -0.5 * h)
        dR = rp[j + 1] - rk4(r, m, s, h); dL = rp[j - 1] - rk4(r, m, s, -h)
        sig = limiter(-dL, dR, self.lim)
        cen = 0.5 * (dR - dL)
        self.limited = float(np.mean(abs(sig - cen) > 1e-14 * (1 + abs(cen))))
        sm = limiter(m - mp[j - 1], mp[j + 1] - m, self.lim)
        rplus, rminus = eq_p + 0.5 * sig, eq_m - 0.5 * sig
        mplus, mminus = m + 0.5 * sm, m - 0.5 * sm
        if np.any(rplus <= 0) or np.any(rminus <= 0):
            return None
        # faces 0..n: left state = '+' of padded cell f+1 (index f in j-arrays), right = '-' of f+2
        rL, mL, rR, mR = rplus[:-1], mplus[:-1], rminus[1:], mminus[1:]
        FL, FR = self.flux(rL, mL), self.flux(rR, mR)
        a = np.maximum(abs(mL / rL) + C, abs(mR / rR) + C)
        F = 0.5 * (FL + FR) - 0.5 * a * (np.stack([rR, mR]) - np.stack([rL, mL]))
        S = np.zeros_like(U)
        ep, em, mc = eq_p[1:-1], eq_m[1:-1], m[1:-1]
        S[1] = ((mc * mc / ep + C ** 2 * ep) - (mc * mc / em + C ** 2 * em)) / h
        return (U - Un) / dt + (F[:, 1:] - F[:, :-1]) / h - S


def order(v):
    return [math.log2(v[i] / v[i + 1]) if v[i + 1] > 0 and v[i] > 0 else float('nan') for i in range(len(v) - 1)]


def run():
    out = {}
    m0 = 0.3
    ns = (25, 50, 100, 200, 400)
    # T1: the two references
    h400 = S_END / 400
    old = r12.exact(m0, -2.5 * h400, S_END + 2.5 * h400)
    new = exact853(m0, -2.5 * h400, S_END + 2.5 * h400)
    sc = (np.arange(400) + 0.5) * h400
    out['T1_reference'] = {'max_abs_RK45_dense_minus_DOP853': float(np.max(abs(old(sc) - new(sc)))),
                           'mean_abs': float(np.mean(abs(old(sc) - new(sc))))}
    print('T1 RK45 dense output vs DOP853 at the N=400 centres: max %.2e mean %.2e' % (
        out['T1_reference']['max_abs_RK45_dense_minus_DOP853'], out['T1_reference']['mean_abs']))
    for sch, lim in (('FO', 'minmod'), ('MHR', 'mc'), ('MEQ', 'mc'), ('MEQ', 'vanleer')):
        tr, er, mu, its, la = [], [], [], [], []
        for n in ns:
            hn = S_END / n
            rex = exact853(m0, -2.5 * hn, S_END + 2.5 * hn)
            P = MEQ(n, m0, sch, lim, rex)
            Ue = np.stack([rex(P.s), np.full(n, m0)])
            R = P.residual(Ue, Ue, 1e300)
            tr.append(float(np.max(abs(R[:, 2:-2])))); la.append(P.limited)
            U, hist = P.newton(Ue, 1e300, U0=Ue, tol=1e-13, itmax=60)
            er.append(float(np.mean(abs(U[0] - Ue[0])))); mu.append(float(np.max(abs(U[1] - m0)))); its.append(len(hist))
        out['%s_%s' % (sch, lim)] = {'N': list(ns), 'residual_of_exact_state': tr, 'residual_order': order(tr),
                                     'L1_rho_error_of_discrete_steady_state': er, 'L1_order': order(er),
                                     'max_abs_m_minus_m0': mu, 'newton_iterations': its, 'limited_fraction': la}
        print('%-12s resid(exact) %s order %s | L1 %s order %s | max|m-m0| %.1e | Newton %s' % (
            sch + '/' + lim, ' '.join('%.1e' % v for v in tr), ' '.join('%.2f' % v for v in order(tr)),
            ' '.join('%.1e' % v for v in er), ' '.join('%.2f' % v for v in order(er)), max(mu), its))
    # T4: truncation order of MEQ on a smooth non-equilibrium state (analytic operator)
    rho_f = lambda s: 1.0 + 0.08 * np.sin(2 * math.pi * s / S_END) - 0.02 * s / S_END
    m_f = lambda s: 0.3 + 0.05 * np.cos(2 * math.pi * s / S_END)
    drho = lambda s: 0.08 * 2 * math.pi / S_END * np.cos(2 * math.pi * s / S_END) - 0.02 / S_END
    dm = lambda s: -0.05 * 2 * math.pi / S_END * np.sin(2 * math.pi * s / S_END)
    tr4 = {}
    for lim in ('mc', 'vanleer'):
        v = []
        for n in ns:
            hn = S_END / n
            P = MEQ(n, 0.3, 'MEQ', lim, rho_f)
            P.grho = (rho_f(P.gs[0]), rho_f(P.gs[1]))
            s = P.s
            U = np.stack([rho_f(s), m_f(s)])
            R = P.residual(U, U, 1e300)
            r, m = U
            L1 = dm(s)
            L2 = 2 * m * dm(s) / r - m * m / r ** 2 * drho(s) + C ** 2 * drho(s) + r * G * dzds(s) + K * m * abs(m) / r
            e = np.stack([R[0] - L1, R[1] - L2])[:, 3:-3]
            v.append(float(np.mean(abs(e))))
        tr4[lim] = {'N': list(ns), 'L1_truncation': v, 'order': order(v)}
        print('T4 MEQ/%s truncation (non-equilibrium smooth state, L1, interior): %s order %s' % (
            lim, ' '.join('%.1e' % x for x in v), ' '.join('%.2f' % x for x in order(v))))
    out['T4_truncation_non_equilibrium'] = tr4
    # T5: mass conservation of one implicit step from a perturbed state (interior telescoping)
    n = 100; hn = S_END / n
    rex = exact853(m0, -2.5 * hn, S_END + 2.5 * hn)
    P = MEQ(n, m0, 'MEQ', 'mc', rex)
    U0 = np.stack([rex(P.s) * (1 + 0.01 * np.exp(-((P.s - 0.5 * S_END) / 0.4) ** 2)), np.full(n, m0)])
    dt = 0.05
    U1, hist = P.newton(U0, dt, tol=1e-13, itmax=40)
    R = P.residual(U1, U0, dt)
    out['T5_step'] = {'newton_iterations': len(hist), 'final_residual': hist[-1], 'min_rho': float(U1[0].min()),
                      'mass_change': float(np.sum(U1[0] - U0[0]) * hn), 'sum_mass_residual_times_h': float(np.sum(R[0]) * hn)}
    print('T5 implicit step dt=%.2f: Newton %d its, residual %.1e, min rho %.4f' % (dt, len(hist), hist[-1], U1[0].min()))
    json.dump(out, open(sys.argv[1] if len(sys.argv) > 1 else 'muscl_equilibrium_flow.json', 'w'), indent=1)


if __name__ == '__main__':
    run()
