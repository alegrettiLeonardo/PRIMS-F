#!/usr/bin/env python3
"""Round 10 P0.4: side limits of the IMPLEMENTED Fanning law (mod_void_helpers: ffan/Dffan,
calcular_fatrito) at Re = 2000 and 2300, in double and at 50 digits (mpmath), for the gas
hydraulic diameter of the P250_N51 junction pipe cell (stratified geometry
alpha = 1 - g + sin(2 pi g)/(2 pi), D_g = alpha D / (1 - g + sin(pi g)/pi)).
Also the wall shear tau = f rho u|u|/2 and its Re-derivative on both sides at fixed (rho, D_g)
(u = Re mu/(rho D_g)). Usage: fanning_audit.py OUT.json [alpha]"""
import json, sys
import mpmath as mp
mp.mp.dps = 50
D, EPS, MUG, RHOG = mp.mpf('0.05254'), mp.mpf('4.6e-5'), mp.mpf('1.85e-5'), None


def f_turb(re, ed):
    q = mp.mpf('5.8506') / re ** mp.mpf('0.8981') + ed ** mp.mpf('1.1098') / mp.mpf('2.8257')
    b = ed / mp.mpf('3.7065') - (mp.mpf('5.0452') / re) * mp.log10(q)
    return 1 / (4 * mp.log10(b)) ** 2


def ffan(re, ed):
    if re < 2000:
        return 16 / re
    if re > 2300:
        return f_turb(re, ed)
    return ((re - 2000) * f_turb(mp.mpf(2300), ed) + (2300 - re) * mp.mpf(16) / 2000) / 300


def main():
    out = sys.argv[1]
    alpha = mp.mpf(sys.argv[2]) if len(sys.argv) > 2 else mp.mpf('0.559804871104')
    g = mp.findroot(lambda g: 1 - g + mp.sin(2 * mp.pi * g) / (2 * mp.pi) - alpha, mp.mpf('0.45'))
    dg = alpha * D / (1 - g + mp.sin(mp.pi * g) / mp.pi)
    ed = EPS / dg
    res = dict(alpha=float(alpha), D_g_m=float(dg), eps_over_Dg=float(ed), points={})
    h = mp.mpf('1e-20')
    for re0 in (2000, 2300):
        re0 = mp.mpf(re0)
        fl, fr = ffan(re0 - h, ed), ffan(re0 + h, ed)
        dl = mp.diff(lambda r: ffan(r, ed), re0 - mp.mpf('1e-10'))
        dr = mp.diff(lambda r: ffan(r, ed), re0 + mp.mpf('1e-10'))
        res['points'][str(int(re0))] = dict(f_minus=float(fl), f_plus=float(fr), jump_f=float(fr - fl),
                                            dfdRe_minus=float(dl), dfdRe_plus=float(dr), jump_dfdRe=float(dr - dl),
                                            relative_jump_slope=float((dr - dl) / max(abs(dl), abs(dr))))
        # wall shear tau(Re) = f(Re) * rho u^2/2 with u = Re mu/(rho Dg): tau = f Re^2 mu^2/(2 rho Dg^2)
        # its log-derivative d ln tau/d ln Re = Re f'/f + 2 on each side
        res['points'][str(int(re0))]['dlntau_dlnRe_minus'] = float(re0 * dl / fl + 2)
        res['points'][str(int(re0))]['dlntau_dlnRe_plus'] = float(re0 * dr / fr + 2)
    json.dump(res, open(out, 'w'), indent=1)
    print(json.dumps(res, indent=1))


if __name__ == '__main__':
    main()
