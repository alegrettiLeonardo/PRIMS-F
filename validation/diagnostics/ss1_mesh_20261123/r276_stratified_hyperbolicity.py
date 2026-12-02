#!/usr/bin/env python3
"""R27.6 P1/P2 -- independent hyperbolicity and interfacial-stability analysis of the PRIMS-F stratified pipe closure.

DIAGNOSTIC ONLY (never used by the solver). Independent of the solver code: own EOS and pressure recovery, own
transcription of the stratified closure (Burr eq. 8 / Taitel-Dukler momentum equilibrium as documented in
audits/r27_5_*/STRATIFIED_CLOSURE_DERIVATION.md), own derivatives (high-precision numerical differentiation in
mpmath; the solver's analytic Jacobian DFduj is NOT used), own eigen-analysis through the constrained pencil.

Nondimensional formulation (solver scales: omega_P = P_l0, omega_rho = rho_l0, omega_u = max(jl, jg)):
  W = (alpha, p, u_l, u_g), constrained by the closure R(W) = 0
  U(W) = ((1-alpha) rho_l(p), alpha rho_g(p), U1 u_l + U2 u_g)
  F(W) = (U1 u_l, U2 u_g, U1 u_l^2 + U2 u_g^2 + Pi p),       Pi = omega_P/(omega_rho omega_u^2)
  pencil P(lam) = [B - lam M ; grad_W R]  (4 x 4),  M = dU/dW,  B = dF/dW
  det P(lam) = d3 lam^3 + d2 lam^2 + d1 lam + d0 ; Delta = discriminant of the monic cubic (> 0: 3 distinct real)
Cross-check (command 'states'): A = dF/dU obtained by differentiating F(W(U)), with W(U) recovered at high precision.

Interfacial stability (SI), Barnea & Taitel (1992) eqs. [4], [12]-[14], [17]; Taitel & Dukler (1976) eq. [25];
combined criterion of Barnea (1991a) as summarized by Barnea & Taitel (1992, p. 828).

usage:
  r276_stratified_hyperbolicity.py states   RUN_DIR OUT_TSV [first last] [--trial]
  r276_stratified_hyperbolicity.py curve    RUN_DIR CELL OUT_TSV DP_MAX NSTEPS [--down] [--trial] [--lock]
  r276_stratified_hyperbolicity.py hugoniot RUN_DIR CELL OUT_TSV DP_MAX NSTEPS [--down] [--trial] [--lock]
  r276_stratified_hyperbolicity.py map      RUN_DIR CELL OUT_TSV NA NU UGMIN UGMAX [--p=P]
RUN_DIR holds run_metadata.txt and last_rejected_state.dat (array cell indices; pipe = cells with theta < 0).
"""
import re
import sys
import mpmath as mp

mp.mp.dps = 40
PI = mp.pi
FI = mp.mpf('0.0142')
# interfacial-velocity transition: 'SOLVER' (linear factor 1.8 -> 1.0 on 2000 < Re_l < 2200, as in the solver) or, for
# the R27.6 sensitivity study only, 'POWER:k' (monotone power law, see R_si). Environment variable R276_UI_VARIANT.
import os as _os
_v = _os.environ.get('R276_UI_VARIANT', 'SOLVER')
UI_VARIANT = 'SOLVER' if _v == 'SOLVER' else 'POWER'
UI_K = mp.mpf(_v.split(':')[1]) if UI_VARIANT == 'POWER' else None
UI_RE2 = mp.mpf(2200) if UI_VARIANT == 'SOLVER' else mp.mpf(2000) * mp.mpf('1.8') ** (1 / UI_K)          # interfacial Fanning factor of the solver (Cohen & Hanratty ~0.014)


def read_nml(path):
    d = {}
    for line in open(path):
        m = re.match(r'\s*([A-Z0-9_]+)=\s*(.*?)\s*,?\s*$', line)
        if m:
            d[m.group(1)] = m.group(2).strip().strip('"').strip()
    return d


def read_state(path):
    rows = {}
    with open(path) as f:
        f.readline()
        t, dt, nrm, code = f.readline().split()
        for line in f:
            v = line.split()
            if len(v) < 9:
                continue
            i = int(v[0])
            rows[i] = dict(theta=mp.mpf(v[1]), width=mp.mpf(v[2]), old=[mp.mpf(x) for x in v[3:6]],
                           trial=[mp.mpf(x) for x in v[6:9]])
    return float(t), float(dt), rows


class Model:
    def __init__(self, nml):
        f = lambda k: mp.mpf(nml[k])
        self.D = f('D'); self.eps = f('EPS'); self.rl0 = f('RHO_L0'); self.pl0 = f('P_L0'); self.Cl = f('CL')
        self.mul = f('MU_L'); self.mug = f('MU_G'); self.g = f('G')
        jl, jg = f('JL'), f('JG')
        self.Cg = mp.sqrt(f('RG') * f('TGAS')) if nml['GAS_EOS'] == 'ISOTHERMAL' else f('CG_FIXED')
        self.wP, self.wr = self.pl0, self.rl0
        self.wc = mp.sqrt(self.wr / self.wP)
        self.wu = max(jl, jg) if max(jl, jg) > 0 else mp.mpf(1)
        self.nCl, self.nCg = self.Cl * self.wc, self.Cg * self.wc
        self.Pi = self.wP / (self.wr * self.wu ** 2)
        self.area = PI * self.D ** 2 / 4
        self._gc = {}
        self.lock = None            # None: solver branches; dict: frozen branch ids (diagnostic only)

    # ---------------- EOS (nondimensional; rho_l0 = P_l0 = 1) ----------------
    def rho_l(self, p):
        return 1 + (p - 1) / self.nCl ** 2

    def rho_g(self, p):
        return p / self.nCg ** 2

    def pressure(self, U1, U2):
        a = 1 - 1 / self.nCl ** 2
        q = U2 * (self.nCg / self.nCl) ** 2
        b = a - U1 - q
        d = mp.sqrt(b * b + 4 * a * q)
        y = 2 * a * q / (b + d) if b > 0 else (d - b) / 2
        return y * self.nCl ** 2

    # ---------------- geometry and friction (SI) ----------------
    def gamma(self, alpha):
        k = mp.nstr(alpha, 45)
        if k in self._gc:
            return self._gc[k]
        f = lambda x: x - mp.sin(2 * PI * x) / (2 * PI) - (1 - alpha)
        lo, hi = mp.mpf(0), mp.mpf(1)
        for _ in range(70):
            mid = (lo + hi) / 2
            if f(mid) > 0:
                hi = mid
            else:
                lo = mid
        x = (lo + hi) / 2
        for _ in range(6):
            x = x - f(x) / (1 - mp.cos(2 * PI * x))
        if len(self._gc) > 20000:
            self._gc.clear()
        self._gc[k] = x
        return x

    def geom(self, alpha):
        gm = self.gamma(alpha)
        gi = mp.sin(PI * gm) / PI
        return gm, gi, (1 - alpha) * self.D / gm, alpha * self.D / (1 - gm + gi)

    @staticmethod
    def chen(Re, eD):
        q = mp.mpf('5.8506') / Re ** mp.mpf('0.8981') + eD ** mp.mpf('1.1098') / mp.mpf('2.8257')
        b = eD / mp.mpf('3.7065') - (mp.mpf('5.0452') / Re) * mp.log10(q)
        return 1 / (-4 * mp.log10(b)) ** 2

    def ffan(self, eD, Re, br=None):
        if br is not None:
            if br == 0:
                return 16 / Re
            if br == 2:
                return self.chen(Re, eD)
            ft = self.chen(mp.mpf(2300), eD)
            return ((Re - 2000) * ft + (2300 - Re) * (mp.mpf(16) / 2000)) / 300
        if Re < 2000:
            return 16 / Re
        if Re > 2300:
            return self.chen(Re, eD)
        ft = self.chen(mp.mpf(2300), eD)
        return ((Re - 2000) * ft + (2300 - Re) * (mp.mpf(16) / 2000)) / 300

    @staticmethod
    def wall_branch(Re):
        return 0 if Re < 2000 else (2 if Re > 2300 else 1)

    @staticmethod
    def int_branch(Re):
        return 0 if Re <= 2000 else (2 if Re >= UI_RE2 else 1)

    def tau(self, rho, u, dh, mu, br=None):
        Re = rho * abs(u) * dh / mu
        b = self.wall_branch(Re) if br is None else br
        if b == 0:
            return 8 * mu * u / dh
        return self.ffan(self.eps / dh, Re, b) * rho * u * abs(u) / 2

    def R_si(self, alpha, rl, rg, ul, ug, theta):
        """Burr eq. 8 / B&T (1992) eq. [4] multiplied by A/(pi D) (sign convention of B&T: F)."""
        gm, gi, dl, dg = self.geom(alpha)
        rel = rl * abs(ul) * dl / self.mul
        lk = self.lock or {}
        bi = lk.get('int', self.int_branch(rel))
        if bi == 0:
            ui = mp.mpf('1.8') * ul
        elif bi == 2:
            ui = ul
        elif UI_VARIANT == 'SOLVER':
            ui = ul * (mp.mpf('1.8') * (2200 - rel) + (rel - 2000)) / 200
        else:
            # R27.6 diagnostic alternative (NOT the solver closure): u_i = 1.8 u_l (2000/Re_l)^k between Re_l = 2000
            # and Re_2 = 2000*1.8^(1/k); continuous at both ends, d u_i/d u_l = (1-k) f >= 0 (monotone).
            ui = mp.mpf('1.8') * ul * (mp.mpf(2000) / rel) ** UI_K
        tl = self.tau(rl, ul, dl, self.mul, lk.get('wl'))
        tg = self.tau(rg, ug, dg, self.mug, lk.get('wg'))
        ti = FI * rg * (ug - ui) * abs(ug - ui) / 2
        return (tg * (1 - gm) / alpha - tl * gm / (1 - alpha) + ti * gi * (1 / (1 - alpha) + 1 / alpha)
                - (rl - rg) * self.g * self.area * mp.sin(theta) / (PI * self.D))

    def R(self, W, th):
        a, p, ul, ug = W
        return self.R_si(a, self.rho_l(p) * self.wr, self.rho_g(p) * self.wr, ul * self.wu, ug * self.wu, th) / (
            self.wr * self.wu ** 2)

    def reynolds(self, W):
        a, p, ul, ug = W
        gm, gi, dl, dg = self.geom(a)
        rl, rg = self.rho_l(p) * self.wr, self.rho_g(p) * self.wr
        return rl * abs(ul * self.wu) * dl / self.mul, rg * abs(ug * self.wu) * dg / self.mug

    def branches_of(self, W):
        rel, reg = self.reynolds(W)
        return dict(wl=self.wall_branch(rel), int=self.int_branch(rel), wg=self.wall_branch(reg))

    def switch_distance(self, W):
        rel, reg = self.reynolds(W)
        d = [abs(rel - s) / s for s in (2000, UI_RE2, 2300)] + [abs(reg - s) / s for s in (2000, 2300)]
        return min(d)

    # ---------------- conservative maps ----------------
    def U(self, W):
        a, p, ul, ug = W
        U1, U2 = (1 - a) * self.rho_l(p), a * self.rho_g(p)
        return [U1, U2, U1 * ul + U2 * ug]

    def F(self, W):
        a, p, ul, ug = W
        U1, U2 = (1 - a) * self.rho_l(p), a * self.rho_g(p)
        return [U1 * ul, U2 * ug, U1 * ul ** 2 + U2 * ug ** 2 + self.Pi * p]

    def MB(self, W):
        a, p, ul, ug = W
        rl, rg = self.rho_l(p), self.rho_g(p)
        dl, dg = 1 / self.nCl ** 2, 1 / self.nCg ** 2
        U1, U2 = (1 - a) * rl, a * rg
        M = mp.matrix([[-rl, (1 - a) * dl, 0, 0],
                       [rg, a * dg, 0, 0],
                       [-rl * ul + rg * ug, (1 - a) * dl * ul + a * dg * ug, U1, U2]])
        B = mp.matrix([[-rl * ul, (1 - a) * dl * ul, U1, 0],
                       [rg * ug, a * dg * ug, 0, U2],
                       [-rl * ul ** 2 + rg * ug ** 2, (1 - a) * dl * ul ** 2 + a * dg * ug ** 2 + self.Pi, 2 * U1 * ul,
                        2 * U2 * ug]])
        return M, B

    def gradR(self, W, th):
        g = []
        for k in range(4):
            def fk(x, k=k):
                w = list(W)
                w[k] = x
                return self.R(w, th)
            g.append(mp.diff(fk, W[k]))
        return g

    # ---------------- characteristic analysis ----------------
    def pencil(self, W, th, cache=None):
        M, B = self.MB(W)
        c = self.gradR(W, th) if cache is None else cache
        return M, B, c

    def charpoly(self, W, th):
        M, B, c = self.pencil(W, th)
        sc = max(abs(B[i, j]) for i in range(3) for j in range(4)) / max(abs(M[i, j]) for i in range(3) for j in range(4))
        lams = [mp.mpf(0), sc, -sc, 2 * sc]
        vals = []
        for lam in lams:
            P = mp.matrix(4, 4)
            for i in range(3):
                for j in range(4):
                    P[i, j] = B[i, j] - lam * M[i, j]
            for j in range(4):
                P[3, j] = c[j]
            vals.append(mp.det(P))
        V = mp.matrix([[lam ** k for k in range(4)] for lam in lams])
        d = mp.lu_solve(V, mp.matrix(vals))
        d0, d1, d2, d3 = d[0], d[1], d[2], d[3]
        a2, a1, a0 = d2 / d3, d1 / d3, d0 / d3
        disc = 18 * a2 * a1 * a0 - 4 * a2 ** 3 * a0 + a2 ** 2 * a1 ** 2 - 4 * a1 ** 3 - 27 * a0 ** 2
        roots = mp.polyroots([d3, d2, d1, d0], maxsteps=400, extraprec=200)
        roots = sorted(roots, key=lambda z: (mp.re(z), mp.im(z)))
        return dict(coef=(d3, d2, d1, d0), disc=disc, roots=roots, scale=sc, M=M, B=B, c=c)

    def eigvec(self, cp, lam):
        M, B, c = cp['M'], cp['B'], cp['c']
        P = mp.matrix(4, 4)
        for i in range(3):
            for j in range(4):
                P[i, j] = B[i, j] - lam * M[i, j]
        for j in range(4):
            P[3, j] = c[j]
        U, S, V = mp.svd_r(P)
        return [V[3, j] for j in range(4)]

    # ---------------- recovery W(U) ----------------
    def recover(self, Uc, th, ug0=None, scan=True):
        U1, U2, U3 = Uc
        p = self.pressure(U1, U2)
        a = U2 / self.rho_g(p)
        G = lambda ug: self.R([a, p, (U3 - U2 * ug) / U1, ug], th)
        roots = []
        if scan:
            um = max(mp.mpf(50), 20 * abs(U3 / (U1 + U2)), 2 * abs(ug0) if ug0 is not None else 0)
            xs = [um * mp.sinh(mp.mpf(k) / 200 * mp.asinh(1000)) / 1000 for k in range(-200, 201)]
            gs = [G(x) for x in xs]
            for k in range(len(xs) - 1):
                if gs[k] == 0 or gs[k] * gs[k + 1] < 0:
                    lo, hi = xs[k], xs[k + 1]
                    flo = gs[k]
                    for _ in range(200):
                        mid = (lo + hi) / 2
                        fm = G(mid)
                        if fm == 0:
                            lo = hi = mid
                            break
                        if (fm > 0) == (flo > 0):
                            lo, flo = mid, fm
                        else:
                            hi = mid
                        if hi - lo < mp.mpf(10) ** (-mp.mp.dps + 5) * max(1, abs(mid)):
                            break
                    roots.append((lo + hi) / 2)
        else:
            roots = [mp.findroot(G, ug0, tol=mp.mpf(10) ** (-2 * mp.mp.dps + 10))]
        Ws = [[a, p, (U3 - U2 * r) / U1, r] for r in roots]
        return Ws

    def A_direct(self, Uc, th, W0):
        A = mp.matrix(3, 3)
        for k in range(3):
            h = mp.mpf(10) ** (-14) * max(abs(Uc[k]), mp.mpf('1e-3'))
            Up, Um = list(Uc), list(Uc)
            Up[k] += h
            Um[k] -= h
            Wp = self.recover(Up, th, W0[3], scan=False)[0]
            Wm = self.recover(Um, th, W0[3], scan=False)[0]
            Fp, Fm = self.F(Wp), self.F(Wm)
            for i in range(3):
                A[i, k] = (Fp[i] - Fm[i]) / (2 * h)
        return A

    # ---------------- interfacial stability (SI) ----------------
    def stability(self, W, th):
        a, p, ul, ug = W
        RL, RG = 1 - a, a
        rl, rg = self.rho_l(p) * self.wr, self.rho_g(p) * self.wr
        UL, UG = ul * self.wu, ug * self.wu
        gm, gi, dl, dg = self.geom(a)
        hD = (1 - mp.cos(PI * gm)) / 2
        Si = self.D * mp.sin(PI * gm)                  # A'_L = dA_L/dh_L
        A = self.area
        rho = rl / RL + rg / RG
        civ = (rl * UL * RG + rg * UG * RL) / (rl * RG + rg * RL)
        dinv = (rl - rg) * self.g * mp.cos(th) * A / (rho * Si) - rl * rg * (UG - UL) ** 2 / (rho ** 2 * RL * RG)
        ULS, UGS = RL * UL, RG * UG
        Fs = lambda rl_, uls, ugs: self.R_si(1 - rl_, rl, rg, uls / rl_, ugs / (1 - rl_), th)
        F_RL = mp.diff(lambda x: Fs(x, ULS, UGS), RL)
        F_ULS = mp.diff(lambda x: Fs(RL, x, UGS), ULS)
        F_UGS = mp.diff(lambda x: Fs(RL, ULS, x), UGS)
        cv = F_RL / (F_UGS - F_ULS)
        vkh = dinv - (cv - civ) ** 2                   # > 0: viscous KH stable  (B&T [12])
        # Taitel & Dukler (1976) [25]: X >= 1 -> stratified unstable (gas velocity only, |U_GS|)
        AG = RG * A
        Fr2 = rg / (rl - rg) * UGS ** 2 / (self.D * self.g * mp.cos(th))
        xtd = Fr2 / (1 - hD) ** 2 * (A / AG) * (Si / self.D) / (AG / self.D ** 2)
        # equilibrium holdups at fixed superficial velocities (B&T structural analysis, [17])
        nroots, which = self.holdup_roots(Fs, RL, ULS, UGS)
        return dict(hD=hD, civ=civ, dinv=dinv, cv=cv, vkh=vkh, ikh=dinv, xtd=xtd, F_RL=F_RL, F_ULS=F_ULS,
                    F_UGS=F_UGS, nroots=nroots, which=which, UL=UL, UG=UG, ULS=ULS, UGS=UGS)

    def holdup_roots(self, Fs, RL, ULS, UGS):
        xs = [mp.mpf(k) / 400 for k in range(1, 400)]
        vals = []
        for x in xs:
            try:
                vals.append(Fs(x, ULS, UGS))
            except (ZeroDivisionError, ValueError):
                vals.append(mp.nan)
        roots = []
        for k in range(len(xs) - 1):
            if mp.isnan(vals[k]) or mp.isnan(vals[k + 1]):
                continue
            if vals[k] * vals[k + 1] < 0:
                roots.append((xs[k] + xs[k + 1]) / 2)
        which = -1
        if roots:
            which = min(range(len(roots)), key=lambda i: abs(roots[i] - RL))
        return len(roots), which

    def regime_flags(self, st):
        """Barnea (1991a) combined criterion (B&T 1992 p. 828): inside VKH stratified; VKH..IKH stratified with roll
        waves (hL/D < 0.5) or slug (hL/D > 0.5); outside IKH non-stratified."""
        if st['ikh'] <= 0:
            return 'NONSTRATIFIED_IKH'
        if st['vkh'] <= 0:
            return 'SLUG_VKH' if st['hD'] > mp.mpf('0.5') else 'ROLL_WAVES_VKH'
        return 'STRATIFIED'


def fmt(x):
    if isinstance(x, mp.mpc):
        return '%s%+.6ej' % (mp.nstr(mp.re(x), 12), float(mp.im(x)))
    return mp.nstr(x, 14) if isinstance(x, mp.mpf) else str(x)


def load(run_dir):
    nml = read_nml(run_dir + '/run_metadata.txt')
    t, dt, rows = read_state(run_dir + '/last_rejected_state.dat')
    return Model(nml), t, dt, rows


def cmd_states(args):
    run_dir, out = args[0], args[1]
    m, t, dt, rows = load(run_dir)
    which = 'trial' if '--trial' in args else 'old'
    rest = [a for a in args[2:] if not a.startswith('--')]
    cells = [i for i in sorted(rows) if rows[i]['theta'] < 0]
    if len(rest) >= 2:
        cells = [i for i in cells if int(rest[0]) <= i <= int(rest[1])]
    hdr = ('cell state nroots alpha p ul ug Re_l Re_g sw_dist disc lam1 lam2 lam3 lamA1 lamA2 lamA3 maxdiff_A '
           'hD UL UG CIV CV dinv vkh xtd F_RL holdup_nroots regime').split()
    with open(out, 'w') as f:
        f.write('# t_nd=%r omega_u=%s Pi=%s source=%s(%s)\n' % (t, fmt(m.wu), fmt(m.Pi), run_dir, which))
        f.write('\t'.join(hdr) + '\n')
        for i in cells:
            Uc, th = rows[i][which], rows[i]['theta']
            Ws = m.recover(Uc, th)
            for W in Ws:
                cp = m.charpoly(W, th)
                try:
                    A = m.A_direct(Uc, th, W)
                    ev = sorted(mp.eig(A)[0], key=lambda z: (mp.re(z), mp.im(z)))
                    md = max(abs(ev[k] - cp['roots'][k]) for k in range(3)) / cp['scale']
                except Exception as e:      # recovery jump across a Reynolds switch, etc.
                    ev, md = [mp.nan] * 3, mp.nan
                st = m.stability(W, th)
                rel, reg = m.reynolds(W)
                row = [i, which, len(Ws), W[0], W[1], W[2], W[3], rel, reg, m.switch_distance(W), cp['disc'],
                       *cp['roots'], *ev, md, st['hD'], st['UL'], st['UG'], st['civ'], st['cv'], st['dinv'],
                       st['vkh'], st['xtd'], st['F_RL'], st['nroots'], m.regime_flags(st)]
                f.write('\t'.join(fmt(x) for x in row) + '\n')
                f.flush()


def curve_rows(m, W, th, cp, st, p0):
    rel, reg = m.reynolds(W)
    return [W[1], W[1] - p0, W[0], W[2], W[3], rel, reg, m.switch_distance(W), cp['disc'], *cp['roots'],
            st['hD'], st['UL'], st['UG'], st['civ'], st['cv'], st['dinv'], st['vkh'], st['xtd'], st['F_RL'],
            st['nroots'], m.regime_flags(st)]


CURVE_HDR = ('p dp alpha ul ug Re_l Re_g sw_dist disc lam1 lam2 lam3 hD UL UG CIV CV dinv vkh xtd F_RL '
             'holdup_nroots regime').split()


def cmd_curve(args):
    """1-family integral curve dW/dp = r/(r_p) from the cell state, RK4 with fixed steps; stops where Delta <= 0."""
    run_dir, cell, out, dpmax, n = args[0], int(args[1]), args[2], mp.mpf(args[3]), int(args[4])
    sgn = -1 if '--down' in args else 1
    m, t, dt, rows = load(run_dir)
    Uc, th = rows[cell]['trial' if '--trial' in args else 'old'], rows[cell]['theta']
    W = m.recover(Uc, th)[0]
    p0 = W[1]
    if '--lock' in args:
        m.lock = m.branches_of(W)
    h = sgn * dpmax / n

    def field(W):
        cp = m.charpoly(W, th)
        if cp['disc'] <= 0:
            raise ArithmeticError('complex')
        lam = mp.re(cp['roots'][0])
        v = m.eigvec(cp, lam)
        return [x / v[1] for x in v], cp

    def project(W):
        G = lambda ug: m.R([W[0], W[1], W[2], ug], th)
        return [W[0], W[1], W[2], mp.findroot(G, W[3])]

    with open(out, 'w') as f:
        f.write('# 1-family integral curve from cell %d of %s, t_nd=%r, %s p, step %s\n' % (
            cell, run_dir, t, 'decreasing' if sgn < 0 else 'increasing', fmt(h)))
        f.write('\t'.join(CURVE_HDR) + '\n')
        for k in range(n + 1):
            cp = m.charpoly(W, th)
            st = m.stability(W, th)
            f.write('\t'.join(fmt(x) for x in curve_rows(m, W, th, cp, st, p0)) + '\n')
            f.flush()
            if k == n:
                break
            try:
                k1, _ = field(W)
                k2, _ = field([W[j] + h / 2 * k1[j] for j in range(4)])
                k3, _ = field([W[j] + h / 2 * k2[j] for j in range(4)])
                k4, _ = field([W[j] + h * k3[j] for j in range(4)])
            except ArithmeticError:
                # bisect the step to the first non-hyperbolic pressure (integral curve, explicit Euler inside)
                lo, hi = mp.mpf(0), h
                for _ in range(40):
                    mid = (lo + hi) / 2
                    try:
                        kk, _ = field(W)
                        Wm = project([W[j] + mid * kk[j] for j in range(4)])
                        if m.charpoly(Wm, th)['disc'] > 0:
                            lo = mid
                        else:
                            hi = mid
                    except ArithmeticError:
                        hi = mid
                f.write('# FIRST_NON_HYPERBOLIC p=%s (bracket %s .. %s from the last accepted point)\n' % (
                    fmt(W[1] + (lo + hi) / 2), fmt(lo), fmt(hi)))
                kk, _ = field(W)
                Wb = project([W[j] + hi * kk[j] for j in range(4)])
                cpb = m.charpoly(Wb, th)
                stb = m.stability(Wb, th)
                f.write('# STATE_BEYOND ' + '\t'.join(fmt(x) for x in curve_rows(m, Wb, th, cpb, stb, p0)) + '\n')
                break
            W = project([W[j] + h * (k1[j] + 2 * k2[j] + 2 * k3[j] + k4[j]) / 6 for j in range(4)])


def cmd_hugoniot(args):
    """1-family Hugoniot locus s (U* - U0) = F(U*) - F(U0), R(W*) = 0, parametrized by p*; Lax and Liu checks."""
    run_dir, cell, out, dpmax, n = args[0], int(args[1]), args[2], mp.mpf(args[3]), int(args[4])
    sgn = -1 if '--down' in args else 1
    m, t, dt, rows = load(run_dir)
    Uc, th = rows[cell]['trial' if '--trial' in args else 'old'], rows[cell]['theta']
    W0 = m.recover(Uc, th)[0]
    U0, F0 = m.U(W0), m.F(W0)
    if '--lock' in args:
        m.lock = m.branches_of(W0)
    cp0 = m.charpoly(W0, th)
    lam0 = [mp.re(z) for z in cp0['roots']]
    v = m.eigvec(cp0, lam0[0])
    v = [x / v[1] for x in v]
    dp0 = sgn * dpmax / n
    x = [W0[0] + dp0 * v[0], W0[2] + dp0 * v[2], W0[3] + dp0 * v[3], lam0[0]]
    hist = []
    with open(out, 'w') as f:
        f.write('# 1-family Hugoniot locus from cell %d of %s, t_nd=%r; left state = cell (pipe), right = U*\n' % (
            cell, run_dir, t))
        f.write('# lambda(U0) = %s\n' % ' '.join(fmt(z) for z in lam0))
        f.write('\t'.join(['s', 'lax1', 'lax2', 'liu'] + CURVE_HDR) + '\n')
        for k in range(1, n + 1):
            ps = W0[1] + k * dp0

            def eqs(a, ul, ug, s):
                W = [a, ps, ul, ug]
                Us, Fs_ = m.U(W), m.F(W)
                return [s * (Us[i] - U0[i]) - (Fs_[i] - F0[i]) for i in range(3)] + [m.R(W, th)]
            try:
                if len(hist) >= 2:
                    x = [2 * hist[-1][j] - hist[-2][j] for j in range(4)]
                sol = mp.findroot(eqs, x, tol=mp.mpf(10) ** (-mp.mp.dps // 2 - 5), maxsteps=80)
                x = [sol[j] for j in range(4)]
            except (ZeroDivisionError, ValueError) as e:
                f.write('# p*=%s: no Hugoniot solution from continuation (%s)\n' % (fmt(ps), e))
                break
            hist.append(x)
            W = [x[0], ps, x[1], x[2]]
            s = x[3]
            cp = m.charpoly(W, th)
            st = m.stability(W, th)
            if cp['disc'] > 0:
                lam = [mp.re(z) for z in cp['roots']]
                lax1 = int(lam[0] < s < lam0[0])
                lax2 = int(s < lam[1])
            else:
                lax1 = lax2 = -1          # U* outside the hyperbolic domain
            liu = int(all(s <= hh[3] + mp.mpf(10) ** (-20) for hh in hist))
            f.write('\t'.join(fmt(y) for y in [s, lax1, lax2, liu] + curve_rows(m, W, th, cp, st, W0[1])) + '\n')
            f.flush()


def cmd_map(args):
    """Hyperbolicity / stability map at the cell pressure: (alpha, u_g) grid, u_l from R = 0 (all roots)."""
    run_dir, cell, out = args[0], int(args[1]), args[2]
    na, nu, ugmin, ugmax = int(args[3]), int(args[4]), mp.mpf(args[5]), mp.mpf(args[6])
    mp.mp.dps = 30
    m, t, dt, rows = load(run_dir)
    Uc, th = rows[cell]['trial' if '--trial' in args else 'old'], rows[cell]['theta']
    p = m.recover(Uc, th)[0][1]
    with open(out, 'w') as f:
        f.write('# map at p=%s (cell %d of %s), u_l from R=0 by scan in [-200,200] (nondim)\n' % (fmt(p), cell, run_dir))
        f.write('alpha\tug\tul\tdisc\tlam1\tlam2\tlam3\tvkh\tdinv\thD\tregime\n')
        for ia in range(na):
            a = mp.mpf('0.05') + mp.mpf('0.9') * ia / (na - 1)
            for iu in range(nu):
                ug = ugmin + (ugmax - ugmin) * iu / (nu - 1)
                G = lambda ul: m.R([a, p, ul, ug], th)
                xs = [mp.mpf(k) / 4 for k in range(-240, 241)]
                prev = G(xs[0])
                for k in range(1, len(xs)):
                    cur = G(xs[k])
                    if prev * cur < 0:
                        try:
                            ul = mp.findroot(G, (xs[k - 1], xs[k]), solver='anderson')
                            W = [a, p, ul, ug]
                            cp = m.charpoly(W, th)
                            st = m.stability(W, th)
                            lam = cp['roots']
                            f.write('\t'.join(fmt(y) for y in [a, ug, ul, cp['disc'], *lam, st['vkh'], st['dinv'],
                                                                st['hD'], m.regime_flags(st)]) + '\n')
                        except (ZeroDivisionError, ValueError):
                            pass
                    prev = cur
                f.flush()


if __name__ == '__main__':
    cmd = sys.argv[1]
    {'states': cmd_states, 'curve': cmd_curve, 'hugoniot': cmd_hugoniot, 'map': cmd_map}[cmd](sys.argv[2:])
