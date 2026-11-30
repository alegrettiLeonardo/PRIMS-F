#!/usr/bin/env python3
"""R27.2 - independent Python mirror of the gas-limit drift relations of module_closure_law (round 27.2):
  SHI_PROFILE: adaptation of Shi et al. (2005) eqs. 4-5 (beta = alpha) and 15 (reduction factor) to the Bendiksen family;
  SHI2005    : Shi et al. (2005) eqs. 1, 4-6, 9-11, 15, 22/23 with the original ECLIPSE parameters.
Written from the equations (not from the Fortran). Derivatives for the verification by high-precision numerical
differentiation (mpmath, 40 digits) - independent of the analytic / complex-step derivatives of the Fortran.
Subcommands:
  verify TABLE.csv            compare with the Fortran dump of test_gas_limit_closure
  maps OUTDIR                 hyperbolicity / admissibility maps (full pencil with g_alpha, g_p)
  replay CHECKPOINT OUT TGAS  re-evaluate an accepted checkpoint state with every configuration (constitutive replay)
"""
import sys, os, math, csv, json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from r271_closure import Variant, pencil, eos, G, D, PI

KU_X = [2.0, 4.0, 10.0, 14.0, 20.0, 28.0, 50.0]
KU_Y = [0.0, 1.0, 2.1, 2.5, 2.8, 3.0, 3.2]
SIG = 7.28e-2


def ku_table(dh):
    if dh <= KU_X[0]:
        return KU_Y[0] * 1
    if dh >= KU_X[-1]:
        return KU_Y[-1] * 1
    for k in range(6):
        if dh <= KU_X[k + 1]:
            return KU_Y[k] + (KU_Y[k + 1] - KU_Y[k]) / (KU_X[k + 1] - KU_X[k]) * (dh - KU_X[k])


class Ext:
    """mode 'SHI_PROFILE' (on top of a Bendiksen Variant) or 'SHI2005'."""

    def __init__(self, mode, var=None, B=0.3, A=1.2, Bs=0.3, Fv=1.0, a1=0.2, a2=0.4, m0=1.0, n1=0.5, n2=2.0, name=None):
        self.mode, self.var, self.B = mode, var, B
        self.A, self.Bs, self.Fv, self.a1, self.a2, self.m0, self.n1, self.n2 = A, Bs, Fv, a1, a2, m0, n1, n2
        self.name = name or (mode if var is None else var.name + '+' + mode)

    def g(self, j, a, rl, rg, th, mp=None):
        """u_g; works with floats or mpmath numbers (mp = the mpmath module). Branch decisions on float values."""
        fl = float
        sqrt = mp.sqrt if mp else math.sqrt
        if self.mode == 'SHI_PROFILE':
            cd, ud, _, _ = self.var.g(fl(j), th)              # piecewise-polynomial in j: re-evaluate for mp below
            if mp is not None:
                cd, ud = self._family_mp(j, th, mp)
            cl = self.var.branches(th)[0]
            gm = 0 * a
            if fl(a) > self.B:
                gm = (a - self.B) / (1 - self.B)
                if fl(gm) >= 1:
                    gm = 1 + 0 * a
            c0s = cd / (1 + (cd - 1) * gm * gm)
            ct = cl / (1 + (cl - 1) * gm * gm)
            q = a * ct
            s = sqrt(rg / rl)
            return c0s * j + ud * (1 - q) / (q * s + 1 - q)
        # SHI2005
        tv = PI / 2 - th
        m = self.m0 * math.cos(tv)**self.n1 * (1 + math.sin(tv))**self.n2
        vc = (SIG * G * (rl - rg) / rl**2)**0.25
        dh = sqrt(G * (rl - rg) / SIG) * D
        k0 = ku_table(fl(dh))
        if mp is not None:
            # same linear piece, with the mp argument
            for k in range(6):
                if KU_X[k] < fl(dh) <= KU_X[k + 1]:
                    k0 = KU_Y[k] + (KU_Y[k + 1] - KU_Y[k]) / (KU_X[k + 1] - KU_X[k]) * (dh - KU_X[k])
        ku = k0
        vsgf = ku * sqrt(rl / rg) * vc
        ja = j if fl(j) >= 0 else -j
        bf = self.Fv * a * ja / vsgf
        beta = bf if fl(bf) > fl(a) else a
        gm = (beta - self.Bs) / (1 - self.Bs)
        if fl(gm) <= 0:
            gm = 0 * a
        if fl(gm) >= 1:
            gm = 1 + 0 * a
        c0 = self.A / (1 + (self.A - 1) * gm * gm)
        w = (a - self.a1) / (self.a2 - self.a1)
        if fl(w) <= 0:
            w = 0 * a
        if fl(w) >= 1:
            w = 1 + 0 * a
        c0k = (1 - w) * 1.53 + w * c0 * ku
        s = sqrt(rg / rl)
        q = a * c0
        return c0 * j + (1 - q) * c0k * vc * m / (q * s + 1 - q)

    def _family_mp(self, j, th, mp):
        """Bendiksen family coefficients with an mp argument (same piece as the float evaluation)."""
        v = self.var
        cl, ul, ch, uh = v.branches(th)
        if v.downflow == 'B1984' and float(j) < 0:
            return v.c0d + 0 * j, ul + 0 * j
        fr = (j if float(j) >= 0 else -j) / v.vref
        fa, fb = v.fint(th)
        if v.blend == 'STEP' or float(fr) <= fa:
            return (cl + 0 * j, ul + 0 * j) if (float(fr) < fa or v.blend != 'STEP') else (ch + 0 * j, uh + 0 * j)
        if float(fr) >= fb:
            return ch + 0 * j, uh + 0 * j
        x = (fr - fa) / (fb - fa)
        w = x if v.blend in ('LINEAR', 'WLINEAR') else x * x * (3 - 2 * x)
        cd = cl + w * (ch - cl)
        if v.blend == 'VBHERM':
            h, t = fb - fa, x
            vl, vh, sl, sh = cl * fa * v.vref + ul, ch * fb * v.vref + uh, cl * v.vref, ch * v.vref
            vb = (1 + 2 * t) * (1 - t)**2 * vl + t * (1 - t)**2 * h * sl + t * t * (3 - 2 * t) * vh + t * t * (t - 1) * h * sh
            return cd, vb - cd * fr * v.vref
        return cd, ul + w * (uh - ul)

    def derivs(self, j, a, rl, rg, th, h=1e-6):
        """(g, dg/dj, dg/da, dg/drl, dg/drg) by central differences in float (for the maps)."""
        g0 = self.g(j, a, rl, rg, th)
        hj, ha = h * max(1.0, abs(j)), h * min(a, 1 - a)
        d = [(self.g(j + hj, a, rl, rg, th) - self.g(j - hj, a, rl, rg, th)) / (2 * hj),
             (self.g(j, a + ha, rl, rg, th) - self.g(j, a - ha, rl, rg, th)) / (2 * ha),
             (self.g(j, a, rl * (1 + h), rg, th) - self.g(j, a, rl * (1 - h), rg, th)) / (2 * h * rl),
             (self.g(j, a, rl, rg * (1 + h), th) - self.g(j, a, rl, rg * (1 - h), th)) / (2 * h * rg)]
        return [g0] + d


CONFIGS = {
    'BBN_LINEAR+SHI_PROFILE': lambda: Ext('SHI_PROFILE', Variant('BBN', 'LINEAR')),
    'BBN_STEP+SHI_PROFILE': lambda: Ext('SHI_PROFILE', Variant('BBN', 'STEP')),
    'B1984_VBHERM_DOWN+SHI_PROF': lambda: Ext('SHI_PROFILE', Variant('B1984', 'VBHERM', downflow='B1984')),
    'B1984_SMOOTH_DOWN+SHI_PROF': lambda: Ext('SHI_PROFILE', Variant('B1984', 'SMOOTH', downflow='B1984')),
    'SHI2005': lambda: Ext('SHI2005'),
}


def verify(path):
    import mpmath as mpm
    mpm.mp.dps = 40
    worst = {}
    n = 0
    for r in csv.DictReader(open(path)):
        e = [mk for k_, mk in CONFIGS.items() if k_[:24] == r['config'][:24]][0]()
        th = math.radians(float(r['theta_deg']))
        j, a, rl, rg = (float(r[k]) for k in ('j', 'alpha', 'rho_l', 'rho_g'))
        ref = [float(r[k]) for k in ('g', 'dgdj', 'dgda', 'dgdrl', 'dgdrg')]
        g0 = e.g(j, a, rl, rg, th)
        x = [mpm.mpf(j), mpm.mpf(a), mpm.mpf(rl), mpm.mpf(rg)]
        der = []
        for k in range(4):
            def f(t, k=k):
                y = list(x); y[k] = t
                return e.g(y[0], y[1], y[2], y[3], th, mp=mpm)
            der.append(float(mpm.diff(f, x[k])))
        w = worst.setdefault(r['config'], [0.0] * 5)
        for k, (u, v) in enumerate(zip([g0] + der, ref)):
            w[k] = max(w[k], abs(u - v) / max(1.0, abs(v)) if k < 2 else abs(u - v) / max(1e-3, abs(v)))
        n += 1
    print('rows', n, '(relative deviations g, dg/dj, dg/dalpha, dg/drho_l, dg/drho_g)')
    for c, w in worst.items():
        print('  %-28s ' % c + ' '.join('%.2e' % x for x in w))
    return worst


def classify(e, p, a, j, th):
    rl, rg, kl, kg = eos(p)
    g0, gj, ga, grl, grg = e.derivs(j, a, rl, rg, th)
    gp = grl * kl + grg * kg
    M, B = pencil(p, a, j, g0, gj, ga, gp)
    eps = rl - a * (rl - rg) * gj
    cm = np.linalg.cond(M)
    lam = np.linalg.eigvals(np.linalg.solve(M.T, B.T).T)       # A = B M^-1
    cx = np.max(np.abs(lam.imag)) > 1e-8 * max(1.0, np.max(np.abs(lam)))
    lr = np.sort(lam.real)
    gap = min(lr[1] - lr[0], lr[2] - lr[1])
    if cx:
        cls = 'NON_HYPERBOLIC'
    elif cm > 1e14:
        cls = 'ILL_CONDITIONED'
    elif gap <= 1e-9 * max(1.0, np.max(np.abs(lr))):
        cls = 'NOT_STRICT'
    else:
        cls = 'STRICTLY_HYPERBOLIC'
    return cls, eps / rl, lr, g0, cm, gap


def maps(out):
    os.makedirs(out, exist_ok=True)
    alphas = np.concatenate([np.linspace(0.002, 0.9, 120), 1 - np.geomspace(0.1, 1e-4, 40)])
    js = np.concatenate([np.linspace(-3.0, 6.0, 91), [-1e-3, -1e-4, 1e-4, 1e-3, -0.02, 0.02]])
    thetas = [2.334, 10, 20, 30, 37.5, 45, 60, 76.3, 90]
    rows = []
    for name, mk in CONFIGS.items():
        e = mk()
        for p in (1.0e5, 2.0e5, 3.0e5):
            cnt = {}
            stats = dict(min_eps=9.0, min_gap=1e9, max_l2_ug=0.0, min_ac=1e9, max_ac=0.0, worst=None)
            for thd in thetas:
                th = math.radians(thd)
                for a in alphas:
                    for j in js:
                        try:
                            cls, er, lr, g0, cm, gap = classify(e, p, float(a), float(j), th)
                        except Exception:
                            cls = 'EVAL_FAIL'; er = float('nan'); lr = np.zeros(3); g0 = 0; gap = 0
                        cnt[cls] = cnt.get(cls, 0) + 1
                        if cls == 'STRICTLY_HYPERBOLIC':
                            stats['min_eps'] = min(stats['min_eps'], er)
                            if gap < stats['min_gap']:
                                stats['min_gap'] = gap; stats['worst'] = (thd, float(a), float(j))
                            stats['max_l2_ug'] = max(stats['max_l2_ug'], abs(lr[1] - g0))
                            stats['min_ac'] = min(stats['min_ac'], 0.5 * (lr[2] - lr[0]))
                            stats['max_ac'] = max(stats['max_ac'], 0.5 * (lr[2] - lr[0]))
                        elif cls != 'EVAL_FAIL' and stats.get('first_bad') is None:
                            stats['first_bad'] = (cls, thd, float(a), float(j), er)
            tot = sum(cnt.values())
            row = dict(config=name, p_bar=p / 1e5, states=tot, **{k: cnt.get(k, 0) for k in
                       ('STRICTLY_HYPERBOLIC', 'NON_HYPERBOLIC', 'NOT_STRICT', 'ILL_CONDITIONED', 'EVAL_FAIL')},
                       min_eps_over_rl=stats['min_eps'], min_eig_gap=stats['min_gap'], min_gap_at=stats['worst'],
                       max_abs_lam2_minus_ug=stats['max_l2_ug'], min_acoustic=stats['min_ac'], max_acoustic=stats['max_ac'],
                       first_non_strict=stats.get('first_bad'))
            rows.append(row)
            print('%-28s p %.0f bar: %s' % (name, p / 1e5, {k: v for k, v in row.items() if k not in ('config', 'p_bar')}), flush=True)
    with open(os.path.join(out, 'map_summary_r272.csv'), 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)


def read_checkpoint(path):
    L = open(path).read().split('\n')
    hdr = L[1].split()
    nrow, step, tcur, wt, wu, wrho, wP = int(hdr[0]), int(hdr[3]), float(hdr[5]), float(hdr[7]), float(hdr[8]), float(hdr[9]), float(hdr[10])
    cells = []
    for ln in L[2:2 + nrow]:
        x = ln.split()
        if len(x) < 7:
            continue
        u1 = float(x[4]) + (float(x[7]) if len(x) > 7 else 0.0)
        cells.append(dict(i=int(x[0]), theta=float(x[2]), U=(u1 * wrho, float(x[5]) * wrho, float(x[6]) * wrho * wu)))
    return dict(step=step, t=tcur * wt, cells=cells)


def recover(e, U, th, cg2):
    """SI conservative state -> (p, alpha, rl, rg, list of roots j) by own EOS inversion and a root scan in j."""
    from scipy.optimize import brentq
    u1, u2, u3 = U
    RL0, P0, CL = 997.05, 101325.0, 1498.0
    # u1/rl(p) + u2 cg2/p = 1 with rl = RL0 + (p - P0)/CL^2: quadratic in p
    a_ = 1.0 / CL**2; b_ = RL0 - P0 * a_
    # (u1 p + u2 cg2 (b_ + a_ p)) = p (b_ + a_ p)  ->  a_ p^2 + (b_ - u1 - u2 cg2 a_) p - u2 cg2 b_ = 0
    A_, B_, C_ = a_, b_ - u1 - u2 * cg2 * a_, -u2 * cg2 * b_
    p = (-B_ + math.sqrt(B_ * B_ - 4 * A_ * C_)) / (2 * A_)
    rl, rg = b_ + a_ * p, p / cg2
    a = u2 / rg
    f = lambda j: rl * j - a * (rl - rg) * e.g(j, a, rl, rg, th) - u3
    grid = np.linspace(-60, 60, 24001)
    fv = np.array([f(x) for x in grid])
    roots = [brentq(f, grid[k], grid[k + 1], xtol=1e-14, rtol=1e-15) for k in range(len(grid) - 1) if fv[k] * fv[k + 1] < 0]
    return p, a, rl, rg, roots


def replay(ck, outp, tgas):
    cg2 = 287.0 * tgas
    st = read_checkpoint(ck)
    res = dict(checkpoint=ck, time_s=st['t'], step=st['step'], configs={})
    riser = [c for c in st['cells'] if c['theta'] > 0.02 and c['U'][1] > 0]
    for name, mk in list(CONFIGS.items()) + [('BBN_LINEAR (R27 control)', None)]:
        e = mk() if mk else None
        out = []
        for c in riser:
            if e is None:
                class _B:  # plain Bendiksen LINEAR without gas limit
                    v = Variant('BBN', 'LINEAR')
                    def g(self, j, a, rl, rg, th, mp=None):
                        return self.v.ug(j, th)
                    def derivs(self, j, a, rl, rg, th, h=1e-6):
                        cd, ud, dg, _ = self.v.g(j, th)
                        return [cd * j + ud, dg, 0.0, 0.0, 0.0]
                e_ = _B()
            else:
                e_ = e
            p, a, rl, rg, roots = recover(e_, c['U'], c['theta'], cg2)
            if not roots:
                out.append(dict(cell=c['i'], alpha=a, nroots=0)); continue
            j = min(roots, key=abs)
            cls, er, lr, g0, cm, gap = classify(e_, p, a, j, c['theta'])
            out.append(dict(cell=c['i'], theta_deg=math.degrees(c['theta']), alpha=a, p=p, nroots=len(roots), j=j,
                            u_g=g0, eps_over_rl=er, cls=cls, lam=[float(x) for x in lr]))
        nonh = [o for o in out if o.get('cls') == 'NON_HYPERBOLIC']
        multi = [o['cell'] for o in out if o.get('nroots', 0) > 1]
        res['configs'][name] = dict(cells=out, non_hyperbolic_cells=[o['cell'] for o in nonh], multi_root_cells=multi,
                                    min_eps_over_rl=min(o.get('eps_over_rl', 9) for o in out))
        print('%-28s non-hyperbolic cells %s; multi-root cells %s; min eps/rl %.4f; max alpha %.4f' % (
            name, [o['cell'] for o in nonh], multi, res['configs'][name]['min_eps_over_rl'], max(o['alpha'] for o in out)))
    json.dump(res, open(outp + '.json', 'w'), indent=1)


if __name__ == '__main__':
    cmd = sys.argv[1]
    if cmd == 'verify':
        verify(sys.argv[2])
    elif cmd == 'maps':
        maps(sys.argv[2])
    elif cmd == 'replay':
        replay(sys.argv[2], sys.argv[3], float(sys.argv[4]))
