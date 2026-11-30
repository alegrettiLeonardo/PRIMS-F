#!/usr/bin/env python3
"""R26 P1.2: the published Chexal (1992) countercurrent C3 (Eqs. 3-35..3-38, p.268) near the liquid reversal, 40
digits, and the three conservative recoveries of the VERTICAL published correlation at alpha = 0.43 (fixture
properties). usage: r26_c3_limit.py OUT.json CHEXAL_REF_DIR"""
import json, sys
import mpmath as mp
sys.path.insert(0, sys.argv[2])
from chexal_ref import _c3_down, _M, paper_eval
mp.mp.dps = 40
M = _M(True, 40); d = mp.mpf('0.05254')
rl, rg, D, G, MUL, MUG, SIG = mp.mpf('997.10355196950070'), mp.mpf('1.8826835227437966'), d, mp.mpf('9.81'), mp.mpf('0.89e-3'), mp.mpf('1.85e-5'), mp.mpf('0.0728')
out = dict(c3_down=[], note='C3_UP(Re_f -> 0+) = max(0.5, 2 exp(0)) = 2 (Eq. 3-34); C3_DOWN(r) = 2 (C10/2)^B2 (Eq. 3-35)')
for k in (-1000, -300, -100, -40, -20, -14, -10, -6, -3, 0, 1, 2, 3, 4, 5):
    r = mp.mpf(10) ** k
    c3, c10, b2 = _c3_down(M, r, d)
    jl = r * MUL / (rl * d)
    out['c3_down'].append(dict(Re_f=float(r) if k > -300 else f"1e{k}", jl_m_s=mp.nstr(jl, 6), C10=mp.nstr(c10, 12), C3=mp.nstr(c3, 12)))
    print(f"|Re_f| 1e{k:5d}  |j_l| {mp.nstr(jl, 4):>10}  C10 {mp.nstr(c10, 8):>12}  C3 {mp.nstr(c3, 8)}")
# three recoveries, vertical, alpha 0.43, U3* inside the band [U3_rev, U3(0-)] found by the float map
a = mp.mpf('0.43'); th = mp.mpf(0)


def jg_of(jl):
    f = lambda x: x - a * (lambda c: c[0] * (jl + x) + c[1])(paper_eval(a, jl, x, th, rl, rg, D, G, MUL, MUG, SIG, policy='paper', mp=True))
    return mp.findroot(f, mp.mpf('0.36'), tol=mp.mpf(10) ** -32)


def U3(jl):
    return rl * jl + rg * jg_of(jl)


u_rev = U3(mp.mpf(0)); u_m = U3(-mp.mpf(10) ** -300)
out['U3_at_jl_0'] = mp.nstr(u_rev, 15); out['U3_at_jl_-1e-300'] = mp.nstr(u_m, 15)
print('U3(jl=0) =', mp.nstr(u_rev, 12), ' U3(jl=-1e-300) =', mp.nstr(u_m, 12))
target = (u_rev + u_m) / 2
ks = list(range(-2000, -300, 50)) + list(range(-300, -1))
grid = sorted([-mp.mpf(10) ** k for k in ks] + [mp.mpf(0)] + [mp.mpf(10) ** k for k in range(-12, -1)])
vals = [U3(x) - target for x in grid]
out['U3_profile'] = [(mp.nstr(x, 5), mp.nstr(v + target, 10)) for x, v in zip(grid, vals)]
roots = []


def bisect(x0, x1, v0):
    lg = x0 < 0 and x1 < 0          # bisect in log|jl| on the countercurrent side
    for _ in range(400):
        xm = -mp.mpf(10) ** ((mp.log10(-x0) + mp.log10(-x1)) / 2) if lg else (x0 + x1) / 2
        vm = U3(xm) - target
        if vm == 0: return xm
        if (vm < 0) == (v0 < 0): x0, v0 = xm, vm
        else: x1 = xm
        if abs(x1 - x0) <= abs(x1) * mp.mpf(10) ** -30: break
    return (x0 + x1) / 2


for x0, x1, v0, v1 in zip(grid[:-1], grid[1:], vals[:-1], vals[1:]):
    if v0 == 0: roots.append(x0)
    elif v0 * v1 < 0:
        roots.append(bisect(x0, x1, v0))
out['target_U3'] = mp.nstr(target, 15); out['roots_jl'] = [mp.nstr(r, 10) for r in roots]
out['roots_check'] = [mp.nstr(U3(r) - target, 5) for r in roots]
print('U3* =', mp.nstr(target, 10), 'roots j_l:', [mp.nstr(r, 6) for r in roots], 'residuals', out['roots_check'])
json.dump(out, open(sys.argv[1], 'w'), indent=1)
