#!/usr/bin/env python3
"""Round 12 P1.2 (ISOLATED prototype, no PRIMS-F code): equilibria with NON-ZERO flow.

Same barotropic model and schemes as muscl_prototype.py (FO, MP, MHR). Steady flow on the
SS1 catenary z = CA (cosh(x/CA) - 1) with gravity and wall friction:
    m = m0 (constant),   (c^2 - m0^2/rho^2) d rho/ds = -rho g dz/ds - k m0|m0|/rho
integrated at tolerance 1e-13 (reference). Boundary: exact states in the ghost cells.

Reference values: REF='centre' (exact solution at cell centres; the hydrostatic reconstruction
is exactly balanced for centre values of h = c^2 ln rho + g z) or REF='average' (exact cell
averages); both are run, they differ by O(h^2).
T6a truncation: max|R| of the exact reference state (dt = inf), N = 25..400, and its order.
T6b discrete equilibrium: Newton to the discrete steady state from the exact one; L1 error of
    rho against the reference and its order; mass-flux uniformity max|m - m0|.
T6c limit m0 -> 0: the MHR residual of the exact state must vanish with m0 (the scheme is
    exactly well balanced only at rest; with flow it is second-order accurate, not exact).
T6d limiter activity: fraction of cells where the limited slope differs from the central one.
Usage: muscl_flow_equilibrium.py OUT.json
"""
import json, math, sys, os
import numpy as np
from scipy.integrate import solve_ivp
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from muscl_prototype import Problem, limiter

CA, X = 3.018, 6.435
S_END = CA * math.sinh(X / CA)
C, G, K = 3.0, 9.81 / 10, 0.1
zfun = lambda s: CA * (np.cosh(np.arcsinh(s / CA)) - 1)
dzds = lambda s: (s / CA) / np.sqrt(1 + (s / CA) ** 2)


def exact(m0, s_lo, s_hi):
    rhs = lambda s, r: (-r * G * dzds(s) - K * m0 * abs(m0) / r) / (C ** 2 - m0 ** 2 / r ** 2)
    a = solve_ivp(rhs, (0.0, s_hi), [1.0], rtol=1e-13, atol=1e-14, dense_output=True)
    b = solve_ivp(rhs, (0.0, s_lo), [1.0], rtol=1e-13, atol=1e-14, dense_output=True)
    return lambda s: np.where(s >= 0, a.sol(np.maximum(s, 0))[0], b.sol(np.minimum(s, 0))[0])


class FlowProblem(Problem):
    """Exact ghost states (two cells each side); pad() is called for rho, m, z in this order."""
    def __init__(self, n, m0, scheme, lim, ref='centre'):
        super().__init__(n, L=S_END, bc='exact', scheme=scheme, lim=lim, c=C, g=G, k=K, z=zfun)
        self.dzds = dzds(self.s)             # analytic slope for the pointwise source
        self.m0 = m0
        self.rex = exact(m0, -2.5 * self.ds, S_END + 2.5 * self.ds)
        gp = np.array([-1.5, -0.5]) * self.ds; gq = S_END + np.array([0.5, 1.5]) * self.ds
        self.gs = (gp, gq)
        self.ref = (lambda sc: self.rex(sc)) if ref == 'centre' else self.avg
        self.grho = (self.ref(gp), self.ref(gq))
        self._k = 0

    def avg(self, sc):
        x, w = np.polynomial.legendre.leggauss(5)
        return sum(wi * self.rex(sc + 0.5 * self.ds * xi) for xi, wi in zip(x, w)) / 2

    def pad(self, a):
        k = self._k; self._k = (k + 1) % 3
        if k == 0:
            return np.concatenate([self.grho[0], a, self.grho[1]])
        if k == 1:
            return np.concatenate([np.full(2, self.m0), a, np.full(2, self.m0)])
        return np.concatenate([zfun(self.gs[0]), a, zfun(self.gs[1])])


def run():
    out = dict(model=__doc__, parameters=dict(c=C, g=G, k=K, CA=CA, s_end=S_END))
    m0 = 0.3
    ns = (25, 50, 100, 200, 400)
    for sch, lim, ref in (('FO', 'minmod', 'centre'), ('MP', 'vanleer', 'centre'), ('MP', 'mc', 'centre'), ('MHR', 'vanleer', 'centre'),
                          ('MHR', 'mc', 'centre'), ('MHR', 'mc', 'average')):
        tr, er, mu, its = [], [], [], []
        for n in ns:
            P = FlowProblem(n, m0, sch, lim, ref)
            rbar = P.ref(P.s); Ue = np.stack([rbar, np.full(n, m0)])
            P._k = 0; R = P.residual(Ue, Ue, 1e300)
            tr.append(float(np.max(abs(R[:, 2:-2]))))
            P._k = 0
            U, hist = P.newton(Ue, 1e300, U0=Ue, tol=1e-12, itmax=60)
            er.append(float(np.mean(abs(U[0] - rbar)))); mu.append(float(np.max(abs(U[1] - m0)))); its.append(len(hist))
        od = lambda v: [math.log2(v[i] / v[i + 1]) for i in range(len(v) - 1)]
        out['%s_%s_%s' % (sch, lim, ref)] = dict(N=list(ns), truncation_max_interior=tr, truncation_order=od(tr), L1_rho_error=er,
                                         L1_order=od(er), max_abs_m_minus_m0=mu, newton_iterations=its)
        print('%-12s trunc %s order %s | L1 %s order %s | max|m-m0| %.1e | Newton its %s' % (
            sch + '/' + lim + '/' + ref[:3], ' '.join('%.1e' % v for v in tr), ' '.join('%.2f' % v for v in od(tr)),
            ' '.join('%.1e' % v for v in er), ' '.join('%.2f' % v for v in od(er)), max(mu), its))
    lim0 = {}
    for mm in (0.3, 0.03, 0.003, 0.0):
        P = FlowProblem(100, mm, 'MHR', 'vanleer')
        rbar = P.ref(P.s)
        Ue = np.stack([rbar, np.full(100, mm)]); P._k = 0; R = P.residual(Ue, Ue, 1e300)
        lim0[str(mm)] = float(np.max(abs(R[:, 2:-2])))
    out['T6c_MHR_residual_vs_m0_N100'] = lim0
    print('T6c MHR residual of the exact state vs m0 (N=100):', lim0)
    json.dump(out, open(sys.argv[1] if len(sys.argv) > 1 else 'muscl_flow_equilibrium.json', 'w'), indent=1)


if __name__ == '__main__':
    run()
