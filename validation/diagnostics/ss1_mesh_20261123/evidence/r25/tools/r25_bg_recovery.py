"""R25 P4.1: Bhagwat & Ghajar (2014, IJMF 59) drift-flux correlation at the critical inclined state of fixture 1071.

State (R24 P4.1, cell 94 of A14_C2_CPL_N51 at 64.494 s): air-water, D = 52.54 mm, 16.85 deg from vertical
(theta = 73.15 deg from horizontal), alpha = 0.4296, rho_l = 997.10, rho_g = 1.883 kg/m3, mu_l = 0.89 mPa s,
sigma = 0.072 N/m, roughness 4.6e-5 m. Eqs. (10), (11), (13)-(16), (17)-(19) of the paper (C1 = 0.2, circular pipe;
upward pipe so Eq. 12/20 do not apply). Quality x = rho_g j_g / (rho_g j_g + rho_l j_l).
For fixed alpha, j_g(j_l) solves j_g = alpha (C0 j + Ugm) with j = j_l + j_g; U3 = rho_l j_l + rho_g j_g.
Outputs: C0, Ugm, the derivative dU3/dj_l (recovery is a function iff U3 is monotone), the kinematic wave speed
c_k = d j_g / d alpha at fixed j, and the domain limit: (1 - x)^1.5 is real only for x <= 1 (j_l >= 0 when j_g > 0).
usage: r25_bg_recovery.py OUT_JSON
"""
import json, math, sys

D, th, al = 0.05254, math.radians(90 - 16.85), 0.4296
rl, rg, mul, sig, eps, g = 997.10, 1.883, 0.89e-3, 0.072, 4.6e-5, 9.81


def colebrook(re):
    f = 0.005
    for _ in range(200):
        f_new = (-4.0 * math.log10(eps / D / 3.7 + 1.256 / (re * math.sqrt(f)))) ** -2
        if abs(f_new - f) < 1e-15:
            break
        f = f_new
    return f_new


def bg(jl, jg, a=al):
    j = jl + jg
    re = j * rl * D / mul
    beta = jg / j
    x = rg * jg / (rg * jg + rl * jl)
    if x > 1.0:
        return None  # (1 - x)^1.5 not real: outside the published domain
    ftp = colebrook(re)
    c0inf = 0.2 - 0.2 * math.sqrt(rg / rl) * ((2.6 - beta) ** 0.15 - math.sqrt(ftp) * (1 - x) ** 1.5)  # Eq. (11)
    r = rg / rl
    c0 = (2 - r ** 2) / (1 + (re / 1000) ** 2) + (math.sqrt((1 + r ** 2 * math.cos(th)) / (1 + math.cos(th))) ** ((1 - a) ** 0) * 0
          if False else 0)
    term = (math.sqrt((1 + r ** 2 * math.cos(th)) / (1 + math.cos(th)))) ** (1 - a)
    c0 = (2 - r ** 2) / (1 + (re / 1000) ** 2) + ((term ** (2 / 5)) + c0inf) / (1 + (1000 / re) ** 2)  # Eq. (10)
    la = math.sqrt(sig / (g * (rl - rg))) / D
    c2 = 1.0 if mul / 0.001 <= 10 else (0.434 / math.log10(mul / 0.001)) ** 0.15
    c3 = 1.0 if la >= 0.025 else (la / 0.025) ** 0.9
    ugm = (0.35 * math.sin(th) + 0.45 * math.cos(th)) * math.sqrt(g * D * (rl - rg) / rl) * (1 - a) ** 0.5 * c2 * c3  # Eq. (16)
    return c0, ugm, x, re, la, c3


def jg_of(jl, a=al):
    jg = 0.3
    for _ in range(400):
        r = bg(jl, jg, a)
        if r is None:
            return None
        new = a * (r[0] * (jl + jg) + r[1])
        if abs(new - jg) < 1e-15:
            return new
        jg = 0.5 * (jg + new)
    return jg


out = {'state': {'D_m': D, 'theta_from_horizontal_deg': math.degrees(th), 'alpha': al, 'rho_l': rl, 'rho_g': rg},
       'La': math.sqrt(sig / (g * (rl - rg))) / D, 'La_19mm': math.sqrt(sig / (g * (rl - rg))) / 0.019,
       'Eo': g * (rl - rg) * D ** 2 / sig, 'Eo_19mm': g * (rl - rg) * 0.019 ** 2 / sig, 'scan': []}
prev = None
for k in range(-12, 0):
    pass
jls = [10 ** (-e) for e in (1, 1.5, 2, 2.5, 3, 4, 6, 9, 12)]
for jl in jls + [0.0, -1e-9, -1e-6, -1e-3]:
    jg = jg_of(jl) if jl >= 0 else None
    row = {'jl': jl}
    if jg is None:
        # outside the domain for any positive j_g: x = rho_g jg/(rho_g jg + rho_l jl) > 1
        row['status'] = 'UNDEFINED: x > 1, (1-x)^1.5 not real (no countercurrent branch in the published correlation)'
    else:
        c0, ugm, x, re, la, c3 = bg(jl, jg)
        h = 1e-7
        ck = (jg_of_alpha(jl, jg) if False else None)
        row.update({'jg': jg, 'j': jl + jg, 'C0': c0, 'Ugm': ugm, 'x': x, 'Re_tp': re, 'U3': rl * jl + rg * jg})
    out['scan'].append(row)
# derivative of U3 along the cocurrent side and the kinematic wave speed at j_l = 1e-3
def u3(jl):
    return rl * jl + rg * jg_of(jl)
for jl in (1e-1, 1e-2, 1e-3, 1e-6):
    h = jl * 1e-4
    d = (u3(jl + h) - u3(jl - h)) / (2 * h)
    out.setdefault('dU3_djl', {})[str(jl)] = d
# kinematic wave speed c_k = d jg / d alpha at fixed j (j = j_l + j_g fixed), near the reversal
def jg_at(a, jtot):
    jg = 0.5 * jtot
    for _ in range(400):
        r = bg(jtot - jg, jg, a)
        if r is None:
            return float('nan')
        new = a * (r[0] * jtot + r[1])
        if abs(new - jg) < 1e-15:
            break
        jg = 0.5 * (jg + new)
    return jg
jt = jls[2] + jg_of(jls[2])
out['c_k_at_jl_1e-2'] = (jg_at(al + 1e-6, jt) - jg_at(al - 1e-6, jt)) / 2e-6
# alpha that B&G predicts at the gas flux of the R24 critical state (j = 0.445 m/s, j_l -> 0+)
a_, lo, hi = 0.0, 0.05, 0.95
for _ in range(200):
    a_ = 0.5 * (lo + hi)
    r = bg(1e-12, 0.445, a_)
    if a_ * (r[0] * 0.445 + r[1]) > 0.445:
        hi = a_
    else:
        lo = a_
out['alpha_BG_at_jg_0.445_jl_0'] = a_
json.dump(out, open(sys.argv[1], 'w'), indent=1)
for r in out['scan']:
    print({k: (round(v, 6) if isinstance(v, float) else v) for k, v in r.items()})
print('La', out['La'], 'La(19 mm)', out['La_19mm'], 'Eo', out['Eo'], 'Eo(19 mm)', out['Eo_19mm'])
print('dU3/djl', out['dU3_djl'], 'c_k', out['c_k_at_jl_1e-2'], 'alpha_BG(jg=0.445)', out['alpha_BG_at_jg_0.445_jl_0'])
