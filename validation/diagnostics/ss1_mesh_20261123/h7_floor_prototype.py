#!/usr/bin/env python3
"""P0.4 - independent prototype of the H7 residual floor (no PRIMS-F code is used).

Model: 1D weakly compressible liquid column (the alpha -> 0 limit of a PRIMS-F
cell), nondimensional exactly as PRIMS-F (omega_rho = rho_l0, omega_P = 101325 Pa):

    d_t rho + d_s m = 0
    d_t m   + d_s (m^2/rho + pi_P p) = -rho g_n sin(theta) - k m|m|/rho
    p = P0 + nCl2 (rho - rho0)          (affine liquid EOS, nCl2 = 22081)

Backward Euler, first-order Rusanov flux with LAGGED dissipation coefficient
(frozen at t^n, as PRIMS-F dissipation_mode='LAGGED'), analytic Jacobian,
plain Newton with full steps (no line search, so the floor is not hidden by
backtracking). Boundary: inlet mass flux imposed, outlet pressure imposed.

Three choices of the STORED unknown of the mass equation, all with the SAME
conservative residual R(U) = U^{n+1} - U^n + dt/ds [F] - dt S:
  A  U1 = rho                       (PRIMS-F today: p recovered from U1)
  B  W1 = rho - rho_ref             (constant shift; d U/d W = I)
  C  V1 = p                         (pressure unknown; U1 = rho(p) in the residual)
Measured: Newton residual floor (scaled as PRIMS-F: R1 / max(U1,1e-3),
R3 / max(|U3|,1)), its dependence on dt/ds, the condition number of the
column-scaled Jacobian, and the discrete mass balance per step.

Usage: h7_floor_prototype.py OUT.json
"""
import json
import sys
import numpy as np

EPS = np.finfo(float).eps
NCL2 = (1498.0 ** 2) * 997.05 / 101325.0   # 22081.x, as in PRIMS-F
PI_P = 361.8                                # pi_P of the SS1 deck (round-6 report)
RHO0 = 1.0
P0 = 101325.0 / 101325.0
G_SIN = 2.0e-2                              # nondimensional gravity term (order of SS1 riser)
KFR = 1.0e-2


class Problem:
    def __init__(self, n, ds, dt, form):
        self.n, self.ds, self.dt, self.form = n, ds, dt, form
        self.m_in = 0.53                    # nondim inlet mass flux (order of SS1 jl)
        self.p_out = 2.08                   # nondim outlet pressure (Ps)

    # ---- representation -------------------------------------------------
    def to_state(self, rho, m):
        if self.form == 'A':
            return np.stack([rho, m], 1)
        if self.form == 'B':
            return np.stack([rho - RHO0, m], 1)
        return np.stack([P0 + NCL2 * (rho - RHO0), m], 1)

    def rho_p(self, x):
        """(rho, p) from the stored unknowns; derivative d rho/d x1 and d p/d x1."""
        x1 = x[:, 0]
        if self.form == 'A':
            rho = x1
            p = P0 + NCL2 * (x1 - RHO0)       # cancellation: quantum NCL2*ulp(rho)
            return rho, p, np.ones_like(x1), NCL2 * np.ones_like(x1)
        if self.form == 'B':
            rho = RHO0 + x1
            p = P0 + NCL2 * x1                # x1 is small: no cancellation
            return rho, p, np.ones_like(x1), NCL2 * np.ones_like(x1)
        p = x1
        rho = RHO0 + (x1 - P0) / NCL2
        return rho, p, np.ones_like(x1) / NCL2, np.ones_like(x1)

    def mass_term(self, x):
        """U1 - U1_ref as it enters the residual difference U1^{n+1} - U1^n."""
        if self.form == 'A':
            return x[:, 0]
        if self.form == 'B':
            return x[:, 0]                    # constant shift cancels in the difference
        return (x[:, 0] - P0) / NCL2          # rho - rho0, computed from p without cancellation

    # ---- residual and Jacobian -------------------------------------------
    def residual(self, x, xn, lam):
        n, ds, dt = self.n, self.ds, self.dt
        rho, p, drho, dp = self.rho_p(x)
        m = x[:, 1]
        u = m / rho
        f1 = m
        f2 = m * u + PI_P * p
        # faces: 0 = inlet, n = outlet
        F1 = np.empty(n + 1); F2 = np.empty(n + 1)
        F1[0] = self.m_in; F2[0] = self.m_in ** 2 / rho[0] + PI_P * p[0]
        # outlet: ghost with p_out, same m, rho from EOS
        rho_g = RHO0 + (self.p_out - P0) / NCL2
        fg1 = m[-1]; fg2 = m[-1] ** 2 / rho_g + PI_P * self.p_out
        mt = self.mass_term(x)
        mt_g = (self.p_out - P0) / NCL2 if self.form == 'C' else (rho_g - (RHO0 if self.form == 'B' else 0.0))
        for k in range(1, n + 1):
            if k < n:
                a, b = k - 1, k
                F1[k] = 0.5 * (f1[a] + f1[b]) - 0.5 * lam[k] * (mt[b] - mt[a])
                F2[k] = 0.5 * (f2[a] + f2[b]) - 0.5 * lam[k] * (m[b] - m[a])
            else:
                F1[k] = 0.5 * (f1[-1] + fg1) - 0.5 * lam[k] * (mt_g - mt[-1])
                F2[k] = 0.5 * (f2[-1] + fg2)
        S2 = -rho * G_SIN - KFR * m * np.abs(m) / rho
        mtn = self.mass_term(xn)
        R1 = mt - mtn + dt / ds * (F1[1:] - F1[:-1])
        R2 = m - xn[:, 1] + dt / ds * (F2[1:] - F2[:-1]) - dt * S2
        return np.stack([R1, R2], 1), F1, F2

    def jacobian(self, x, xn, lam, h=1e-7):
        """Column-wise central differences on the stored unknowns (the residual is
        smooth; only the Newton direction depends on it, not the floor)."""
        n = self.n
        J = np.zeros((2 * n, 2 * n))
        for j in range(2 * n):
            c, comp = divmod(j, 2)
            sc = max(abs(x[c, comp]), 1e-3 if comp == 0 else 1.0)
            hh = h * sc
            xp = x.copy(); xp[c, comp] += hh
            xm = x.copy(); xm[c, comp] -= hh
            J[:, j] = (self.residual(xp, xn, lam)[0] - self.residual(xm, xn, lam)[0]).ravel() / (2 * hh)
        return J


def scaled_norm(R, x_old_U):
    s1 = np.maximum(x_old_U[:, 0], 1e-3)
    s2 = np.maximum(np.abs(x_old_U[:, 1]), 1.0)
    return float(max(np.max(np.abs(R[:, 0]) / s1), np.max(np.abs(R[:, 1]) / s2)))


def run(form, dtds, n=40, iters=30, seed=1):
    ds = 1.0 / n
    dt = dtds * ds
    P = Problem(n, ds, dt, form)
    rng = np.random.default_rng(seed)
    s = (np.arange(n) + 0.5) * ds
    p_init = P.p_out + PI_P ** -1 * G_SIN * (1 - s) * 1.0 + 1e-4 * np.sin(3 * s)   # near-hydrostatic
    rho = RHO0 + (p_init - P0) / NCL2
    m = 0.53 + 1e-3 * rng.standard_normal(n)
    xn = P.to_state(rho, m)
    rho_n, _, _, _ = P.rho_p(xn)
    lam = np.full(n + 1, np.sqrt(NCL2 * PI_P) + 1.0)   # frozen (lagged) acoustic dissipation
    x = xn.copy()
    hist = []
    Uold = np.stack([rho_n, xn[:, 1]], 1)
    for k in range(iters):
        R, F1, F2 = P.residual(x, xn, lam)
        hist.append(scaled_norm(R, Uold))
        J = P.jacobian(x, xn, lam)
        dx = np.linalg.solve(J, -R.ravel()).reshape(n, 2)
        x = x + dx
    R, F1, F2 = P.residual(x, xn, lam)
    hist.append(scaled_norm(R, Uold))
    # column-scaled conditioning at the converged state
    J = P.jacobian(x, xn, lam)
    colsc = np.array([max(abs(v), 1e-3) if j % 2 == 0 else max(abs(v), 1.0) for j, v in enumerate(x.ravel())])
    cond_scaled = float(np.linalg.cond(J * colsc[None, :]))
    # discrete mass balance with the U1 = rho reconstructed from the stored unknown
    rho1, _, _, _ = P.rho_p(x)
    bal = float((np.sum(rho1 - rho_n) * ds + dt * (F1[-1] - F1[0])))
    rep_quantum_p = {'A': NCL2 * np.spacing(RHO0), 'B': NCL2 * np.spacing(abs(x[:, 0]).max()),
                     'C': float(np.spacing(np.abs(x[:, 0]).max()))}[form]
    return dict(form=form, dt_over_ds=dtds, residual_history=hist, floor=min(hist[5:]),
                predicted_floor_order=float(dtds * PI_P * rep_quantum_p),
                pressure_quantum=float(rep_quantum_p), cond_column_scaled=cond_scaled,
                mass_balance_abs=bal, mass_balance_over_flux=abs(bal) / (dt * abs(F1[0])))


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else 'h7_floor_prototype.json'
    res = []
    print('form dt/ds   floor(min ||R||_inf it>=5)  predicted (dt/ds)*pi_P*dp_q   p-quantum   cond(J*D)   |mass bal|/flux')
    for dtds in (0.01, 0.03, 0.1, 0.18, 0.3, 1.0):
        for form in 'ABC':
            r = run(form, dtds)
            res.append(r)
            print(f"{form}   {dtds:5.2f}   {r['floor']:12.3e}          {r['predicted_floor_order']:12.3e}        "
                  f"{r['pressure_quantum']:9.2e}  {r['cond_column_scaled']:9.2e}  {r['mass_balance_over_flux']:9.2e}")
    json.dump(dict(model=__doc__, NCL2=NCL2, PI_P=PI_P, eps=EPS, results=res), open(out, 'w'), indent=1)


if __name__ == '__main__':
    main()
