#!/usr/bin/env python3
"""R27.1 - independent Python mirror of the Bendiksen-family closure of module_closure_law (bendiksen_family_si) and of
the riser pencil (M = dU/dW, B = dF/dW, W = (p, alpha, j)).  Verified against the Fortran table (verify_table)."""
import math
import numpy as np

G = 9.81
D = 0.05254
RL0, P0, CL = 997.05, 101325.0, 1498.0      # liquid: rho_l = RL0 + (p - P0)/CL^2
CGAS = 290.7                                # isothermal gas: rho_g = p/CGAS^2
PI = math.pi


class Variant:
    """form: 'BBN' | 'BBN_SIN2' | 'B1984'; blend: 'STEP' | 'LINEAR' (3.495-3.505) | 'WLINEAR' | 'SMOOTH' | 'VBHERM';
    interval: 'B1984' or (fa, fb); downflow: 'ABS' | 'B1984'."""

    def __init__(self, form='BBN', blend='STEP', interval='B1984', downflow='ABS', c0h=1.00, c0v=1.20, v0h=0.471,
                 v0v=0.35, c0d=0.98, d=D, name=None):
        self.form, self.blend, self.interval, self.downflow = form, blend, interval, downflow
        self.c0h, self.c0v, self.v0h, self.v0v, self.c0d, self.d = c0h, c0v, v0h, v0v, c0d, d
        self.name = name or f'{form}/{blend}' + ('' if downflow == 'ABS' else '/DOWN')
        self.vref = math.sqrt(G * d)

    def branches(self, th):
        s, c, v = math.sin(th), math.cos(th), self.vref
        if self.form == 'BBN':
            return 1.05 + 0.15 * s, v * (0.35 * s + 0.54 * c), 1.2, 0.35 * v * s
        if self.form == 'BBN_SIN2':
            return 1.05 + 0.15 * s * s, v * (0.35 * s + 0.54 * c), 1.2, 0.35 * v * s
        return (self.c0h + (self.c0v - self.c0h) * s * s, v * (self.v0v * s + self.v0h * c), self.c0v,
                v * self.v0v * s)

    def fint(self, th):
        if self.blend == 'LINEAR':
            return 3.495, 3.505
        if self.blend == 'STEP':
            fs = 2.3 if (self.form == 'B1984' and th <= PI / 6) else 3.5
            return fs, fs
        if self.interval != 'B1984':
            return self.interval
        if th <= PI / 6:
            fa = 2.3
        elif th >= PI / 4:
            fa = 3.3
        else:
            fa = 2.3 + (th - PI / 6) / (PI / 4 - PI / 6)
        return fa, 3.5

    def g(self, j, th):
        """returns (Cd, Ud, dg/dj, kink)"""
        cl, ul, ch, uh = self.branches(th)
        v = self.vref
        if self.downflow == 'B1984' and j < 0:
            return self.c0d, ul, self.c0d, False
        fr = abs(j) / v
        sg = 1.0 if j >= 0 else -1.0
        fa, fb = self.fint(th)
        if self.blend == 'STEP':
            kink = abs(fr - fa) < 1e-10
            return (cl, ul, cl, kink) if fr < fa else (ch, uh, ch, kink)
        if fr <= fa:
            return cl, ul, cl, (self.blend in ('LINEAR', 'WLINEAR') and abs(fr - fa) < 1e-10)
        if fr >= fb:
            return ch, uh, ch, (self.blend in ('LINEAR', 'WLINEAR') and abs(fr - fb) < 1e-10)
        x = (fr - fa) / (fb - fa)
        if self.blend in ('LINEAR', 'WLINEAR'):
            w, dw = x, 1.0
        else:
            w, dw = x * x * (3 - 2 * x), 6 * x * (1 - x)
        dw /= (fb - fa)
        cd, dcd = cl + w * (ch - cl), dw * (ch - cl)
        if self.blend == 'VBHERM':
            h, t = fb - fa, x
            vl, vh, sl, sh = cl * fa * v + ul, ch * fb * v + uh, cl * v, ch * v
            h00, h10, h01, h11 = (1 + 2 * t) * (1 - t)**2, t * (1 - t)**2, t * t * (3 - 2 * t), t * t * (t - 1)
            d00, d10, d01, d11 = 6 * t * (t - 1), (1 - t) * (1 - 3 * t), 6 * t * (1 - t), t * (3 * t - 2)
            vb = h00 * vl + h10 * h * sl + h01 * vh + h11 * h * sh
            dv = (d00 * vl + d01 * vh) / h + d10 * sl + d11 * sh
            ud, dud = vb - cd * fr * v, dv - dcd * fr * v - cd * v
        else:
            ud, dud = ul + w * (uh - ul), dw * (uh - ul)
        kink = self.blend in ('LINEAR', 'WLINEAR') and (abs(fr - fa) < 1e-10 or abs(fr - fb) < 1e-10)
        return cd, ud, cd + fr * dcd + sg * dud / v, kink

    def ug(self, j, th):
        cd, ud, _, _ = self.g(j, th)
        return cd * j + ud


def eos(p):
    return RL0 + (p - P0) / CL**2, p / CGAS**2, 1.0 / CL**2, 1.0 / CGAS**2


def pencil(p, a, j, gval, gj, ga=0.0, gp=0.0):
    """M = dU/dW, B = dF/dW at W = (p, alpha, j) for u_g = g (general closure: derivatives gj, ga, gp).
    Transcribed from the symbolic derivation (hyp_sym.py)."""
    rl, rg, kl, kg = eos(p)
    g = gval
    M = np.array([[kl * (1 - a), -rl, 0.0],
                  [a * kg, rg, 0.0],
                  [a * g * kg + a * gp * rg - a * gp * rl - kl * (a * g - j), a * ga * rg + g * rg - rl * (a * ga + g),
                   a * gj * rg - rl * (a * gj - 1)]])
    q = a * g - j                      # = -(1 - alpha) u_l
    B = np.array([[-a * gp * rl - kl * q, -rl * (a * ga + g), rl * (1 - a * gj)],
                  [a * (g * kg + gp * rg), rg * (a * ga + g), a * gj * rg],
                  [(-2 * a * gp * rl * q - kl * q * q + (a - 1) * (a * g * g * kg + 2 * a * g * gp * rg + 1)) / (a - 1),
                   (g * rg * (a - 1)**2 * (2 * a * ga + g) - 2 * rl * (a - 1) * q * (a * ga + g) + rl * q * q) / (a - 1)**2,
                   2 * (a * g * gj * rg * (a - 1) - rl * q * (a * gj - 1)) / (a - 1)]])
    return M, B


def verify_table(path):
    """max abs deviation of (Cd, Ud, g, dgdj) against the Fortran dump of test_bendiksen_variants."""
    import csv
    forms = {0: 'BBN', 1: 'BBN_SIN2', 2: 'B1984'}
    blends = {0: 'STEP', 1: 'WLINEAR', 2: 'SMOOTH', 3: 'VBHERM'}
    worst = [0.0] * 4
    n = 0
    v = Variant()
    for r in csv.DictReader(open(path)):
        var = Variant(forms[int(r['form'])], blends[int(r['blend'])], downflow='B1984' if int(r['downflow']) else 'ABS')
        th = math.radians(float(r['theta_deg']))
        j = float(r['fr_signed']) * v.vref
        cd, ud, dg, kink = var.g(j, th)
        ref = [float(r['Cd']), float(r['Ud']), float(r['g']), float(r['dgdj'])]
        for k, x in enumerate([cd, ud, cd * j + ud, dg]):
            worst[k] = max(worst[k], abs(x - ref[k]))
        n += 1
    return n, worst


if __name__ == '__main__':
    import sys
    n, w = verify_table(sys.argv[1])
    print(f'rows {n}; max |Python - Fortran|: Cd {w[0]:.2e}, Ud {w[1]:.2e} m/s, g {w[2]:.2e} m/s, dg/dj {w[3]:.2e}')
    # pencil vs finite differences of U(W), F(W)
    var = Variant('B1984', 'SMOOTH')
    th = math.radians(20)

    def UF(W):
        p, a, j = W
        rl, rg, _, _ = eos(p)
        ug = var.ug(j, th)
        ul = (j - a * ug) / (1 - a)
        return (np.array([(1 - a) * rl, a * rg, (1 - a) * rl * ul + a * rg * ug]),
                np.array([(1 - a) * rl * ul, a * rg * ug, (1 - a) * rl * ul**2 + a * rg * ug**2 + p]))
    W0 = np.array([2.0e5, 0.6, 2.0])
    cd, ud, dg, _ = var.g(W0[2], th)
    M, B = pencil(*W0, cd * W0[2] + ud, dg)
    Mn, Bn = np.zeros((3, 3)), np.zeros((3, 3))
    for k, h in enumerate([10.0, 1e-6, 1e-6]):
        e = np.zeros(3); e[k] = h
        up, fp = UF(W0 + e); um, fm = UF(W0 - e)
        Mn[:, k] = (up - um) / (2 * h); Bn[:, k] = (fp - fm) / (2 * h)
    print('pencil vs central differences: max rel dev M %.2e, B %.2e' % (np.max(np.abs(M - Mn) / (np.abs(Mn) + 1e-12)),
                                                                        np.max(np.abs(B - Bn) / (np.abs(Bn) + 1e-9))))
