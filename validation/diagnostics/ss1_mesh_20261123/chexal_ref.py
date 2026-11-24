#!/usr/bin/env python3
"""Round 15 (P0.1): two INDEPENDENT references for the Chexal-Lellouche correlation, air-water.

paper_eval()  -- transcription of Chexal, Lellouche, Horowitz & Healzer, Prog. Nucl. Energy 27
                 (1992) 255-295, Section 3 (printed pp.261-269). Equation numbers in comments.
                 Angle = degrees FROM THE VERTICAL (p.261, Fig.3-1); fluxes positive upward.
pclv_nemoto() -- line-by-line port of the Fortran listing of Appendix C of R. H. Nemoto,
                 "Melhoramento de modelo de escoamento multifasico ...", TCC, EPUSP, 2008,
                 printed pp.54-56 (subroutine CDUD_DRIFT adapted from EPRI-PCLV), in SI
                 (the listing's nondimensional factors FJ, P are undone by the caller).

Both are written for float or mpmath numbers (pass mp=True for 40 digits). Nothing here is used
by the solver. policy='paper' refuses what the 1992 text excludes; policy='pclv' follows the
code path of the listing, which has NO guard for inclined countercurrent flow (jf<0<jg): that
continuation is NOT a published extension (p.262: "Countercurrent flow is only considered for
vertical flows"; p.264: horizontal "negative volumetric fluxes should not be used").
"""
import math

try:
    import mpmath
except ImportError:  # pragma: no cover
    mpmath = None

D1 = 0.0381    # Eq.3-38, m
D2 = 0.09144   # Eq.3-33, m


class Domain(Exception):
    pass


class _M:
    def __init__(self, mp=False, dps=40):
        self.mp = mp
        if mp:
            mpmath.mp.dps = dps
            self.f = mpmath.mpf
            self.exp, self.log, self.sqrt = mpmath.exp, mpmath.log, mpmath.sqrt
        else:
            self.f = float
            self.exp, self.log, self.sqrt = math.exp, math.log, math.sqrt

    def n(self, x):
        return self.f(repr(x)) if (self.mp and isinstance(x, float)) else self.f(x)


def _c3_down(M, ref, d):
    """Eqs.3-35..3-38 (p.268). |Ref| enters; exponent 0.4 applies to (|Ref|/350000)."""
    r = abs(ref)
    c10 = (2 * M.exp((r / 350000) ** M.f('0.4'))
           - M.f('1.75') * r ** M.f('0.03') * M.exp(-r / 50000 * (M.f(repr(D1)) / d) ** 2)
           + (M.f(repr(D1)) / d) ** M.f('0.25') * r ** M.f('0.001'))          # Eq.3-36
    b2 = (1 / (1 + M.f('0.05') * (r / 350000))) ** M.f('0.4')                  # Eq.3-37
    return 2 * (c10 / 2) ** b2, c10, b2                                         # Eq.3-35


def _component(M, a, jf, jg, rl, rg, d, g, mul, mug, sigma, horizontal, cc_low=None):
    """One orientation component in source coordinates. Returns dict."""
    ref = rl * jf * d / mul                       # Eq.3-16 (signed, p.264)
    reg = rg * jg * d / mug                       # Eq.3-17
    re = reg if (reg > ref or reg < 0) else ref   # Eq.3-15
    a1 = 1 / (1 + M.exp(-re / 60000))             # Eq.3-14
    b1 = min(M.f('0.8'), a1)                      # Eq.3-13
    ratio = rg / rl
    k0 = b1 + (1 - b1) * ratio ** M.f('0.25')     # Eq.3-11
    r = (1 + M.f('1.57') * ratio) / (1 - b1)      # Eq.3-12
    if horizontal:
        L = M.f('1.125') * a ** M.f('0.6')        # Eq.3-19
    elif reg >= 0:
        L = M.f('1.15') * a ** M.f('0.45')        # Eq.3-7
    else:
        L = M.f('1.05') * a ** M.f('0.25')        # Eq.3-8
    L = min(L, M.f(1))
    c0 = L / (k0 + (1 - k0) * a ** r)             # Eq.3-4a
    if rl / rg <= 18:
        c2 = M.f('0.4757') * M.log(rl / rg) ** M.f('0.7')          # Eq.3-27
    else:
        c5 = M.sqrt(150 / (rl / rg))                                # Eq.3-29
        c2 = M.f(1) if c5 >= 1 else 1 / (1 - M.exp(-c5 / (1 - c5)))  # Eq.3-28
    c7 = (M.f(repr(D2)) / d) ** M.f('0.6')                          # Eq.3-31
    c4 = M.f(1) if c7 >= 1 else 1 / (1 - M.exp(-c7 / (1 - c7)))     # Eqs.3-30, 3-32
    if jf >= 0 and jg >= 0:
        c3 = max(M.f('0.5'), 2 * M.exp(-abs(ref) / 60000))          # Eq.3-34
        kind = 'UP'
    else:
        c3, _, _ = _c3_down(M, ref, d)                              # Eqs.3-35/3-39/3-40
        kind = 'DOWN'
        if cc_low is not None:                                      # Eq.3-41 (jf/jf* supplied)
            c3 = min(c3 * cc_low + 2 * (1 + abs(ref) / 60000) * (1 - cc_low), c3)
            kind = 'CC_LOW'
    v0 = M.f('1.41') * ((rl - rg) * sigma * g / rl ** 2) ** M.f('0.25') * c2 * c3 * c4   # Eq.3-24
    if reg >= 0:
        c9 = (1 - a) ** b1                                          # Eq.3-25
    else:
        c9 = min(M.f('0.7'), (1 - a) ** M.f('0.65'))                # Eq.3-26
        alt = v0 * (1 - a) ** M.f('0.2') / (abs(jf) + abs(jg))      # Eq.3-4b
        c0 = max(c0, alt)
    if horizontal:
        c0 = (1 + a ** M.f('0.05') * (1 - a) ** 2) * c0             # Eq.3-18
    return dict(c0=c0, v0=v0, v=v0 * c9, c3=c3, c2=c2, c4=c4, b1=b1, k0=k0, r=r, L=L, c9=c9,
                ref=ref, reg=reg, kind=kind)


def paper_eval(a, jf, jg, theta_deg, rl, rg, d, g, mul, mug, sigma, policy='paper', mp=False,
               cc_low=None, detail=False):
    """C0 and Vgj for a pipe at theta_deg FROM THE VERTICAL (0 = vertical, 90 = horizontal)."""
    M = _M(mp)
    a, jf, jg, th, rl, rg, d, g, mul, mug, sigma = [M.n(x) for x in
                                                    (a, jf, jg, theta_deg, rl, rg, d, g, mul, mug, sigma)]
    if not (0 <= th <= 90):
        raise Domain('angle')
    if jg < 0 and jf > 0:
        raise Domain('gas down / liquid up is not in the source (p.262)')
    cc = jf < 0 and jg > 0
    if policy == 'paper':
        if cc and th != 0:
            raise Domain('countercurrent only for vertical flows (p.262)')
        if th == 90 and (jf < 0 or jg < 0):
            raise Domain('horizontal: negative fluxes should not be used (p.264)')
    args = (rl, rg, d, g, mul, mug, sigma)
    cv = _component(M, a, jf, jg, *args, horizontal=False, cc_low=cc_low)
    if th == 0:
        out = dict(c0=cv['c0'], vgj=cv['v'], fr=M.f(1), vert=cv, hor=None)
        return out if detail else (out['c0'], out['vgj'])
    down = jg < 0                                   # "for Reg < 0", Eqs.3-3b, 3-22
    if policy == 'pclv' and cc:
        ch = _component(M, a, jf, jg, *args, horizontal=True)       # listing: signed fluxes
    else:
        ch = _component(M, a, abs(jf), abs(jg), *args, horizontal=True)   # pp.264-265, 269
    if not down:
        fr = (90 - th) / 90                                         # Eq.3-3a
        v = fr * cv['v'] + (1 - fr) * ch['v']                       # Eq.3-21
    else:
        fr = M.f(1) if th < 80 else (90 - th) / 10                  # Eq.3-3b
        v = fr * cv['v'] + (fr - 1) * ch['v']                       # Eq.3-22
    c0 = fr * cv['c0'] + (1 - fr) * ch['c0']                        # Eq.3-2
    out = dict(c0=c0, vgj=v, fr=fr, vert=cv, hor=ch)
    return out if detail else (c0, v)


def pclv_nemoto(a, jf, jg, theta_deg, rl, rg, d, g, mul, mug, sigma):
    """Port of Nemoto (2008) Appendix C, SI, float only. theta_deg FROM THE VERTICAL (ORT).

    Differences of the listing from the 1992 text that are reproduced here on purpose:
      * alpha is clipped to [1e-6, 0.999999];
      * RE = R1 only if R1 >= REG and REG > 0, so at jg == 0 exactly RE = REG = 0;
      * exponentials guarded by |arg| < 170 (B1 = 1 or 1e-10 beyond, then min(0.8, .));
      * downflow blending (FR = 1 below 80 deg) is selected by BOTH fluxes negative;
      * no test of inclined countercurrent flow.
    """
    exp = math.exp
    XJG, XJF = jg, jf
    if XJG < 0.0 and XJF > 0.0:
        raise Domain('IMPOSSIBLE CONDITION FOR AJG AND AJL')
    RG, RF, MG, MF, DH, SIG, GRAV = rg, rl, mug, mul, d, sigma, g
    ORT = theta_deg
    AL = a
    FVGJ = 1.0
    FRA = 0.0
    IPAS = 1
    JF, JG = XJF, XJG
    if ORT == 90.0:
        FRA = 1.0
        if XJF < 0.0 and XJG < 0.0:
            JF, JG = abs(XJF), abs(XJG)
            FVGJ = -1.0
    RR = RF / RG
    VJ0 = 1.41 * ((RR - 1.0) * SIG * GRAV / (RR * RF)) ** 0.25
    if RR >= 18.0:
        C5 = math.sqrt(150.0 / RR)
        C2 = 1.0
        if C5 < 1.0:
            ARG = C5 / (1.0 - C5)
            if ARG < 170.0:
                C2 = 1.0 / (1.0 - exp(-ARG))
    else:
        C2 = 0.4757 * (math.log(RR)) ** 0.7
    C11 = 1.0
    C9 = (0.09144 / DH) ** 0.6
    if C9 < 1.0:
        C10 = C9 / (1.0 - C9)
        C11 = 1.0 / (1.0 - exp(-C10))
    CZV = VJV = None
    while True:                                   # label 10
        R1 = RF * JF * DH / MF
        REG = RG * JG * DH / MG
        RE = REG
        if R1 >= REG and REG > 0.0:
            RE = R1
        B1 = 1.0
        if RE < 0.0:
            B1 = 1.0e-10
        if abs(RE / 60000.0) < 170.0:
            B1 = 1.0 / (1.0 + exp(-RE / 60000.0))
        B1 = min(0.8, B1)
        E1 = B1
        if REG < 0.0:
            E1 = 0.65
        KZ = B1 + (1.0 - B1) / (RR ** 0.25)
        R = (1.0 + 1.57 / RR) / (1.0 - B1)
        if R1 < 0.0:                              # label 20
            FIRST = 2.0 * exp((-R1 / 350000.0) ** 0.400)
            POWER = -(R1 / 50000.0) * ((0.0381) / (DH)) ** 2.0
            SEC = 0.0
            if POWER < 170.0:
                SEC = -(1.75 * (-R1) ** 0.030) * exp(-POWER)
            C3 = FIRST + SEC + 1.0 * ((0.0381 / DH) ** 0.250) * (-R1) ** 0.001
            POW2 = (1.0 / (1.0 + 0.05 * (-R1 / 350000.0))) ** 0.4
            C3 = 2.0 * ((C3 / 2.0) ** POW2)
        else:
            C3 = 0.0
            if (R1 / 60000.0) < 170.0:
                C3 = 2.0 * exp(-R1 / 60000.0)
            if C3 < 0.5:
                C3 = 0.5
        FJJ = JF + JG                             # label 30
        VJJ = VJ0 * C11 * C2 * C3
        if AL >= 1.0:
            AL = 0.999999
        if AL <= 0.0:
            AL = 1.0e-6
        ALM1 = 1.0 - AL
        ALTOR = ALM1 ** E1
        if JG < 0.0 and ALTOR > 0.7:
            ALTOR = 0.7
        VJ = VJJ * ALTOR
        L = 1.15 * (AL ** 0.45)
        if JG < 0.0:
            L = 1.05 * AL ** 0.25
        if FRA == 1.0:
            L = 1.125 * AL ** 0.6
        L = min(L, 1.0)
        CZ = L / (KZ + (1.0 - KZ) * (AL ** R))
        if JG < 0.0:
            CZA = -VJJ * (ALM1 ** 0.2) / FJJ
            CZ = max(CZA, CZ)
        if FRA == 1.0:
            CZH = 1.0 + (AL ** 0.05) * ALM1 ** 2
            CZ = CZ * CZH
        GVGJ = VJ
        GCZ = CZ
        if ORT == 0.0 or ORT == 90.0:
            GVGJ = FVGJ * GVGJ
            break
        if IPAS > 1:
            FR = 1.0 - ORT / 90.0
            if XJF < 0.0 and XJG < 0.0:
                FR = 1.0
                if ORT >= 80.0:
                    FR = 9.0 - ORT / 10.0
            GCZ = CZV * FR + GCZ * (1.0 - FR)
            GVGJ = VJV * FR + FVGJ * GVGJ * (1.0 - FR)
            break
        if JF < 0.0 and JG < 0.0:
            JF, JG = abs(JF), abs(JG)
            FVGJ = -1.0
        CZV, VJV = GCZ, GVGJ
        IPAS = 2
        FRA = 1.0
    return GCZ, GVGJ


if __name__ == '__main__':
    kw = dict(rl=1000.0, rg=3.6, d=0.0525018, g=9.8, mul=1e-3, mug=1.8e-5, sigma=0.0728)
    for th in (0.0, 17.25, 87.67, 90.0):
        for jf, jg in ((0.53, 0.05), (0.0, 0.3), (-0.3, -0.05)):
            try:
                p = paper_eval(0.3, jf, jg, th, **kw)
            except Domain as e:
                p = ('DOMAIN', str(e))
            try:
                q = pclv_nemoto(0.3, jf, jg, th, **kw)
            except Domain as e:
                q = ('DOMAIN', str(e))
            print(th, jf, jg, p, q)
