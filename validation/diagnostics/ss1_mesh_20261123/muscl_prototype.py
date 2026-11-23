#!/usr/bin/env python3
"""Round 9 (P1.1): ISOLATED implicit MUSCL prototype (no PRIMS-F code, no SS1 campaign).

Model (barotropic, isothermal sound speed c; s = arc length, z(s) elevation):
    d_t rho + d_s m = 0
    d_t m   + d_s (m^2/rho + c^2 rho) = -rho g dz/ds - k m|m|/rho + q(s)
Backward Euler, residual R(U) = (U - U^n)/dt + (F_{i+1/2} - F_{i-1/2})/ds - S_i, Newton with
the Jacobian of the COMPLETE residual (column differences; 5-point stencil for MUSCL),
full steps with backtracking on ||R||. Rusanov flux in every scheme.

Schemes
  FO   : first order (piecewise constant), pointwise source (reference, as Roe/FV1).
  MP   : MUSCL on primitives (rho, u), limiter minmod | vanleer | mc, pointwise source.
  MHR  : MUSCL with HYDROSTATIC reconstruction (Audusse et al. 2004 type): the limited
         reconstruction acts on h = c^2 ln rho + g z and u; face densities rho = exp((h - g z_f)/c^2);
         the gravity source is the well-balanced pressure correction
         S_i = [c^2 rho_{i+1/2}^- - c^2 rho_{i-1/2}^+] / ds  (exact for the discrete rest state).
Tests (printed and in OUT.json)
  T1 uniform state (periodic): max|R| at U^n = U.
  T2 conservation (periodic, 20 implicit steps of an acoustic pulse): drift of sum(rho ds), sum(m ds).
  T3 spatial order: steady manufactured solution rho* = 1 + 0.2 sin(2 pi s), m* = 0.3, flat,
     source q = d_s(m*^2/rho* + c^2 rho*) + k m*|m*|/rho*, Newton with dt = inf; L1 error vs
     exact CELL AVERAGES, N = 25..400.
  T4 discrete hydrostatic rest on a catenary z = CA (cosh(x/CA) - 1) (walls): max|R| of the
     exact rest state rho = rho0 exp(-g z/c^2) evaluated at cell centres.
  T5 shock tube (rho 2 | 1, u = 0, flat, transmissive): positivity, total-variation increase,
     Newton iterations, at CFL ~ 2 (implicit).
Usage: muscl_prototype.py OUT.json
"""
import json, math, sys
import numpy as np

C, G, K = 1.0, 0.0, 0.0  # defaults; tests override


def limiter(a, b, kind):
    if kind == 'minmod':
        return np.where(a * b > 0, np.sign(a) * np.minimum(abs(a), abs(b)), 0.0)
    if kind == 'vanleer':
        return np.where(a * b > 0, 2 * a * b / (a + b + 1e-300), 0.0)
    if kind == 'mc':
        return np.where(a * b > 0, np.sign(a) * np.minimum.reduce([abs(a + b) / 2, 2 * abs(a), 2 * abs(b)]), 0.0)
    raise ValueError(kind)


class Problem:
    def __init__(self, n, L=1.0, bc='periodic', scheme='FO', lim='minmod', c=1.0, g=0.0, k=0.0, z=None, q=None):
        self.n, self.L, self.bc, self.scheme, self.lim = n, L, bc, scheme, lim
        self.ds = L / n
        self.s = (np.arange(n) + 0.5) * self.ds
        self.sf = np.arange(n + 1) * self.ds
        self.c, self.g, self.k = c, g, k
        self.z = z if z is not None else (lambda s: 0 * s)
        self.zc, self.zf = self.z(self.s), self.z(self.sf)
        self.dzds = np.gradient(self.zc, self.ds) if z is not None else 0 * self.s
        self.q = q

    def pad(self, a):
        if self.bc == 'periodic':
            return np.concatenate([a[-2:], a, a[:2]])
        if self.bc == 'wall':   # reflective: rho even, m odd
            return a
        return np.concatenate([a[:1], a[:1], a, a[-1:], a[-1:]])

    def flux(self, rho, m):
        u = m / rho
        return np.stack([m, m * u + self.c ** 2 * rho])

    def residual(self, U, Un, dt):
        rho, m = U[0], U[1]
        n, ds, c = self.n, self.ds, self.c
        if self.bc == 'wall':
            rp = np.concatenate([rho[1::-1], rho, rho[:-3:-1]])
            mp = np.concatenate([-m[1::-1], m, -m[:-3:-1]])
            zp = np.concatenate([self.zc[1::-1], self.zc, self.zc[:-3:-1]])
        else:
            rp, mp = self.pad(rho), self.pad(m)
            zp = self.pad(self.zc) if self.bc != 'periodic' else np.concatenate([self.zc[-2:], self.zc, self.zc[:2]])
        up = mp / rp
        # left/right states at faces 0..n (between padded cells j=1+f and j=2+f)
        if self.scheme == 'FO':
            rL, rR, uL, uR = rp[1:n + 2], rp[2:n + 3], up[1:n + 2], up[2:n + 3]
        else:
            if self.scheme == 'MHR':
                w = c ** 2 * np.log(rp) + self.g * zp
            else:
                w = rp
            def slopes(v):
                d = np.diff(v)
                return limiter(d[:-1], d[1:], self.lim)  # slope for padded cells 1..n+2
            sw, su = slopes(w), slopes(up)
            # padded cell j (1..n+2) has slope index j-1
            j = np.arange(1, n + 2)
            wL = w[j] + 0.5 * sw[j - 1]; wR = w[j + 1] - 0.5 * sw[j]
            uL = up[j] + 0.5 * su[j - 1]; uR = up[j + 1] - 0.5 * su[j]
            if self.scheme == 'MHR':
                zf = self.zf
                rL = np.exp((wL - self.g * zf) / c ** 2); rR = np.exp((wR - self.g * zf) / c ** 2)
            else:
                rL, rR = wL, wR
        if np.any(rL <= 0) or np.any(rR <= 0):
            return None
        FL, FR = self.flux(rL, rL * uL), self.flux(rR, rR * uR)
        a = np.maximum(abs(uL) + c, abs(uR) + c)
        F = 0.5 * (FL + FR) - 0.5 * a * (np.stack([rR, rR * uR]) - np.stack([rL, rL * uL]))
        if self.bc == 'wall':
            F[0, 0] = 0.0; F[0, -1] = 0.0
        S = np.zeros_like(U)
        if self.scheme == 'MHR':
            # well-balanced gravity (hydrostatic reconstruction): with the cell's own
            # h_i = c^2 ln rho_i + g z_i (no slope), rho_hat at its two faces and
            # S_i = c^2 (rho_hat_{i+1/2} - rho_hat_{i-1/2}) / ds = -rho g dz/ds + O(h^2);
            # at rest rho_hat equals the reconstructed face states, so R = 0 exactly.
            h = c ** 2 * np.log(rho) + self.g * self.zc
            rhat_r = np.exp((h - self.g * self.zf[1:]) / c ** 2)
            rhat_l = np.exp((h - self.g * self.zf[:-1]) / c ** 2)
            S[1] = c ** 2 * (rhat_r - rhat_l) / ds
        else:
            S[1] = -rho * self.g * self.dzds
        S[1] -= self.k * m * abs(m) / rho
        if self.q is not None:
            S += self.q
        R = (U - Un) / dt + (F[:, 1:] - F[:, :-1]) / ds - S
        return R

    def steady_residual(self, U, Un, dt):
        """Steady problem with the (otherwise free) periodic mass fixed: the first equation is
        replaced by sum(rho - rho_target) ds = 0 (rho_target = exact cell averages)."""
        R = self.residual(U, U, 1e300)
        if R is None:
            return None
        R = R.copy(); R[0, 0] = float(np.sum(U[0] - self.mass_target) * self.ds)
        return R

    def newton(self, Un, dt, U0=None, tol=1e-12, itmax=40, steady=False):
        U = (Un if U0 is None else U0).copy()
        hist = []
        res = self.steady_residual if steady else self.residual
        for it in range(itmax):
            R = res(U, Un, dt)
            nr = float(np.max(abs(R)))
            hist.append(nr)
            if nr < tol:
                break
            x = U.ravel(); m = x.size
            J = np.empty((m, m)); r0 = R.ravel()
            for j in range(m):
                h = 1e-7 * max(abs(x[j]), 1.0)
                xp = x.copy(); xp[j] += h
                Rp = res(xp.reshape(U.shape), Un, dt)
                J[:, j] = (Rp.ravel() - r0) / h
            dx = np.linalg.solve(J, -r0)
            lam = 1.0
            for _ in range(30):
                Ut = (x + lam * dx).reshape(U.shape)
                Rt = res(Ut, Un, dt)
                if Rt is not None and np.max(abs(Rt)) < nr:
                    break
                lam /= 2
            U = Ut
        return U, hist


def t1_uniform():
    out = {}
    for sch, lim in (('FO', 'minmod'), ('MP', 'minmod'), ('MP', 'vanleer'), ('MHR', 'mc')):
        P = Problem(64, scheme=sch, lim=lim)
        U = np.stack([np.full(64, 1.3), np.full(64, 0.4)])
        out[sch + '_' + lim] = float(np.max(abs(P.residual(U, U, 0.01))))
    return out


def t2_conservation():
    out = {}
    for sch, lim in (('FO', 'minmod'), ('MP', 'vanleer')):
        P = Problem(100, scheme=sch, lim=lim)
        rho = 1 + 0.1 * np.exp(-((P.s - 0.5) / 0.05) ** 2)
        U = np.stack([rho, 0 * rho]); M0 = U.sum(axis=1) * P.ds
        for _ in range(20):
            U, _ = P.newton(U, 0.02)
        out[sch + '_' + lim] = [float(abs(x)) for x in (U.sum(axis=1) * P.ds - M0)]
    return out


def t3_order():
    c, k, ms = 1.0, 0.1, 0.3
    rho_ex = lambda s: 1 + 0.2 * np.sin(2 * np.pi * s)
    out = {}
    for sch, lim in (('FO', 'minmod'), ('MP', 'vanleer'), ('MP', 'mc')):
        errs = []
        for n in (25, 50, 100, 200, 400):
            P0 = Problem(n, scheme=sch, lim=lim, c=c, k=k)
            sf = P0.sf
            # exact cell averages of rho; m* constant
            def F_ex(s):  # integral of rho_ex
                return s - 0.2 / (2 * np.pi) * np.cos(2 * np.pi * s)
            rbar = (F_ex(sf[1:]) - F_ex(sf[:-1])) / P0.ds
            # source as exact cell average of d_s(flux) + friction
            flux = lambda s: ms ** 2 / rho_ex(s) + c ** 2 * rho_ex(s)
            fr = np.array([np.mean(k * ms * abs(ms) / rho_ex(np.linspace(a, b, 41))) for a, b in zip(sf[:-1], sf[1:])])
            q = np.stack([np.zeros(n), (flux(sf[1:]) - flux(sf[:-1])) / P0.ds + fr])
            P = Problem(n, scheme=sch, lim=lim, c=c, k=k, q=q)
            P.mass_target = rbar
            Ue = np.stack([rbar, np.full(n, ms)])
            U, hist = P.newton(Ue, 1e300, U0=Ue, steady=True, itmax=60)
            errs.append(float(np.mean(abs(U[0] - rbar))))
            res_final = hist[-1]
        orders = [math.log2(errs[i] / errs[i + 1]) for i in range(len(errs) - 1)]
        out[sch + '_' + lim] = dict(L1=errs, observed_order=orders, last_newton_residual=res_final)
    return out


def t4_hydrostatic():
    CA, X = 3.018, 6.435
    s_end = CA * math.sinh(X / CA)
    zfun = lambda s: CA * (np.cosh(np.arcsinh(s / CA)) - 1)
    c, g = 3.0, 9.81 / 10
    out = {}
    for sch, lim in (('FO', 'minmod'), ('MP', 'vanleer'), ('MHR', 'vanleer')):
        res = []
        for n in (25, 50, 100, 200):
            P = Problem(n, L=s_end, bc='wall', scheme=sch, lim=lim, c=c, g=g, z=zfun)
            rho = np.exp(-g * P.zc / c ** 2)
            U = np.stack([rho, 0 * rho])
            R = P.residual(U, U, 1.0)
            res.append(dict(max_all=float(np.max(abs(R))), max_interior=float(np.max(abs(R[:, 2:-2])))))
        out[sch + '_' + lim] = res
    return out


def t5_shock():
    out = {}
    for sch, lim in (('FO', 'minmod'), ('MP', 'minmod'), ('MP', 'vanleer')):
        P = Problem(100, bc='transmissive', scheme=sch, lim=lim)
        rho = np.where(P.s < 0.5, 2.0, 1.0); U = np.stack([rho, 0 * rho])
        tv0 = float(np.sum(abs(np.diff(U[0])))); its = []; minrho = 1e9; tvmax = tv0
        for _ in range(10):
            U, hist = P.newton(U, 0.02)
            its.append(len(hist)); minrho = min(minrho, float(U[0].min()))
            tvmax = max(tvmax, float(np.sum(abs(np.diff(U[0])))))
        out[sch + '_' + lim] = dict(min_rho=minrho, tv_initial=tv0, tv_max=tvmax, newton_iterations=its)
    return out


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else 'muscl_prototype.json'
    res = dict(model=__doc__)
    only = sys.argv[2].split(',') if len(sys.argv) > 2 else None
    for name, f in (('T1_uniform', t1_uniform), ('T2_conservation', t2_conservation), ('T3_order', t3_order),
                    ('T4_hydrostatic', t4_hydrostatic), ('T5_shock', t5_shock)):
        if only and name.split('_')[0] not in only:
            continue
        res[name] = f()
        print(name, json.dumps(res[name]))
    json.dump(res, open(out, 'w'), indent=1)


if __name__ == '__main__':
    main()
