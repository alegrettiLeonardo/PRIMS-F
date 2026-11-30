#!/usr/bin/env python3
"""R26 P1.4: dimensionless groups of countercurrent flow -- Ghiaasiaan et al. (1995) range (abstract, OSTI 46152 /
ANS NSE 119:182-194: air-water, 160 kPa, 25-27 C, D = 19 mm, L = 2.08 m, theta = 0/8/28/45/60 deg from the vertical,
downward j_l 0-0.10 m/s, upward j_g 0-1.50 m/s), the 1071 fixture, and the countercurrent states (u_l < 0) that the
Bendiksen SS1 runs of PRIMS-F actually visit in the riser (fields.csv snapshots). Property values for Ghiaasiaan are
standard air/water at 26 C, 160 kPa (assumed; the paper's own values were not available).
usage: r26_dimless.py OUT.json RUN_DIR [RUN_DIR ...]"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from r26_io import read_table

g = 9.81


def groups(D, rl, rg, mul, mug, sig, jl, jg, thv):
    dr = rl - rg; lap = math.sqrt(sig / (g * dr))
    return dict(Eo=g * dr * D * D / sig, D_star=D / lap, La=lap / D, N_mu=mul / math.sqrt(rl * sig * lap),
                rho_ratio=rg / rl, mu_ratio=mug / mul,
                Fr_l=jl / math.sqrt(g * D), Fr_g=jg / math.sqrt(g * D), Fr_j=(jl + jg) / math.sqrt(g * D),
                Re_l=rl * abs(jl) * D / mul, Re_g=rg * abs(jg) * D / mug,
                jl_star=jl * math.sqrt(rl / (g * D * dr)), jg_star=jg * math.sqrt(rg / (g * D * dr)),
                Ku_l=jl * math.sqrt(rl) / (sig * g * dr) ** 0.25, Ku_g=jg * math.sqrt(rg) / (sig * g * dr) ** 0.25,
                theta_from_vertical_deg=thv)


def rng(rows, k):
    v = [r[k] for r in rows if r.get(k) is not None and math.isfinite(r[k])]
    return [float(min(v)), float(max(v))] if v else None


out = {}
# Ghiaasiaan 1995 envelope (corner states)
G95 = dict(D=0.019, rl=996.8, rg=160e3 / (287.05 * 299.15), mul=0.87e-3, mug=1.84e-5, sig=0.0718)
rows = [groups(G95['D'], G95['rl'], G95['rg'], G95['mul'], G95['mug'], G95['sig'], jl, jg, th)
        for jl in (-0.10, -0.05, -0.01) for jg in (0.05, 0.5, 1.5) for th in (0, 8, 28, 45, 60)]
out['ghiaasiaan1995_envelope'] = {k: rng(rows, k) for k in rows[0]}
# 1071 fixture (cell 94 of A14_C2_CPL_N51, 64.494 s): alpha 0.4296, u_l -> 0, u_g 1.0364
a, ug = 0.42955114982630699, 1.0363969912409341
fx = groups(0.05254, 997.10, 1.8827, 0.89e-3, 1.85e-5, 0.0728, (1 - a) * 1.129e-8, a * ug, 90 - math.degrees(1.2766509426823902))
out['fixture_1071'] = fx
# PRIMS-F SS1 (Bendiksen) countercurrent riser states
cc = []; ntot = 0; pts = []
for d in sys.argv[2:]:
    try:
        h, f = read_table(d, 'fields.csv')
    except FileNotFoundError:
        continue
    c = {k: i for i, k in enumerate(h)}
    s = f[:, c['s_m']]; L = 57.4 + 1e-6
    for row in f[s > L]:
        ntot += 1
        al, ul, ugg, p, th = row[c['alpha']], row[c['ul_m_s']], row[c['ug_m_s']], row[c['p_Pa']], row[c['theta_rad']]
        rl, rg = row[c['rhol_kg_m3']], row[c['rhog_kg_m3']]
        if ul < 0 and 0 < al < 1:
            jl = (1 - al) * ul; jg = al * ugg
            gr = groups(0.05254, rl, rg, 0.89e-3, 1.85e-5, 0.0728, jl, jg, 90 - math.degrees(th)); gr['alpha'] = al
            cc.append(gr); pts.append([gr['jl_star'], gr['jg_star'], gr['theta_from_vertical_deg'], al])
out['primsf_ss1_countercurrent'] = dict(runs=[os.path.basename(x) for x in sys.argv[2:]], riser_states=ntot, countercurrent_states=len(cc),
                                        fraction=len(cc) / max(ntot, 1), ranges={k: rng(cc, k) for k in (cc[0] if cc else {})})
# Wallis flooding margin (m = 1, C = 0.725, the classical air-water value; illustrative, not a closure)
if cc:
    marg = [math.sqrt(max(r['jg_star'], 0)) + math.sqrt(abs(r['jl_star'])) - 0.725 for r in cc]
    out['primsf_ss1_countercurrent']['wallis_margin_C0.725'] = [float(min(marg)), float(np.median(marg)), float(max(marg))]
mg = [math.sqrt(r['jg_star']) + math.sqrt(abs(r['jl_star'])) - 0.725 for r in rows]
out['ghiaasiaan1995_envelope']['wallis_margin_C0.725'] = [float(min(mg)), float(max(mg))]
json.dump(out, open(sys.argv[1], 'w'), indent=1)
for k in ('Eo', 'D_star', 'La', 'rho_ratio', 'Fr_l', 'Fr_g', 'Re_l', 'Re_g', 'jl_star', 'jg_star', 'theta_from_vertical_deg'):
    print(f"{k:24s} G95 {out['ghiaasiaan1995_envelope'][k]}  fixture {fx[k]:.4g}  SS1cc {out['primsf_ss1_countercurrent']['ranges'].get(k) if cc else None}")
print('SS1 riser states', ntot, 'countercurrent', len(cc), 'Wallis margin SS1', out['primsf_ss1_countercurrent'].get('wallis_margin_C0.725'),
      'G95', out['ghiaasiaan1995_envelope']['wallis_margin_C0.725'])
