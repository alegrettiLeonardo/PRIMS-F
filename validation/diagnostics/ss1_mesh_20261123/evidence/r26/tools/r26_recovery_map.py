#!/usr/bin/env python3
"""R26 P1.2/P1.3: conservative recovery maps of the drift-flux closures used by PRIMS-F.

At fixed alpha and densities the recovery solves, for the mixture momentum U3 (SI, kg/m2/s),
    U3 = rho_l j_l + rho_g j_g,   j_g = alpha (C0 (j_l + j_g) + Vgj)          (1)
which is the H(j) = rho_l j - alpha (rho_l - rho_g)(C0 j + Vgj) - U3 = 0 of the prompt with j = j_l + j_g.
The closure curve Gamma = {(j_l, j_g): (1b)} is traced in j_l with ALL inner roots j_g (bracketing on a dense grid
+ Brent), U3 is evaluated along every branch, and for a grid of U3 values the number of recoveries is counted.
Folds (dU3/dj_l = 0), jumps and gaps are reported. Closures:
  CHEXAL_PAPER : Chexal et al. (1992) as published (chexal_ref.paper_eval, policy 'paper'): inclined countercurrent refused
  CHEXAL_PCLV  : unguarded EPRI-PCLV code path of Nemoto (2008) App. C (NOT a published extension), diagnostic only
  BENDIKSEN    : PRIMS-F transcription of BBN 2010 eqs 32-36 (module_closure_law.f90:325-334): Fr = |j|/sqrt(gD),
                 Fr < 3.5: C0 = 1.05 + 0.15 sin(th), Vgj = (0.35 sin th + 0.54 cos th) sqrt(gD); else 1.2, 0.35 sin th sqrt(gD)
  BHAGWAT      : Azevedo, Balino & Burr (2015) transcription (module_closure_law.f90:209-265): defined for j_l, j_g >= 0;
                 the mass-quality factor (1 - x)^1.5 has x = rho_g j_g / (rho_l j_l + rho_g j_g) > 1 whenever j_l < 0
usage: r26_recovery_map.py OUTDIR CHEXAL_REF_DIR
"""
import json, math, os, sys
import numpy as np
from scipy.optimize import brentq
sys.path.insert(0, sys.argv[2])
from chexal_ref import paper_eval, Domain

OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
G, D, MUL, MUG, SIG = 9.81, 0.05254, 0.89e-3, 1.85e-5, 0.0728
FIX = dict(alpha=0.42955114982630699, theta_v_deg=90 - 1.2766509426823902 * 180 / math.pi, rl=997.10355196950070, rg=1.8826835227437966)


def coef_chexal(a, jl, jg, thv, rl, rg, policy):
    return paper_eval(a, jl, jg, thv, rl, rg, D, G, MUL, MUG, SIG, policy=policy)


def coef_bend(a, jl, jg, thv, rl, rg):
    th = math.radians(90 - thv); v = math.sqrt(G * D); fr = abs(jl + jg) / v
    if fr < 3.5:
        return 1.05 + 0.15 * math.sin(th), v * (0.35 * math.sin(th) + 0.54 * math.cos(th))
    return 1.2, 0.35 * v * math.sin(th)


def inner_roots(a, jl, thv, rl, rg, closure, jg_max=6.0):
    """all j_g in (0, jg_max] with j_g = a (C0 (jl+jg) + Vgj)"""
    def g(x):
        if closure == 'BENDIKSEN':
            c0, v = coef_bend(a, jl, x, thv, rl, rg)
        else:
            c0, v = coef_chexal(a, jl, x, thv, rl, rg, 'paper' if closure == 'CHEXAL_PAPER' else 'pclv')
        return x - a * (c0 * (jl + x) + v)
    xs = np.concatenate([np.logspace(-10, -2, 60), np.linspace(0.0105, jg_max, 260)])
    vals = []
    for x in xs:
        try: vals.append(g(x))
        except (Domain, ValueError, ZeroDivisionError, OverflowError): vals.append(np.nan)
    vals = np.array(vals); roots = []
    for i in range(len(xs) - 1):
        if np.isfinite(vals[i]) and np.isfinite(vals[i + 1]) and vals[i] * vals[i + 1] < 0:
            try:
                r = brentq(g, xs[i], xs[i + 1], xtol=1e-16, rtol=1e-15, maxiter=200)
                # a sign change across a jump of the correlation is not a root: check the residual
                if abs(g(r)) <= 1e-9 * max(1.0, abs(r)): roots.append(r)
                else: roots.append(('jump', r))
            except Exception:
                pass
    return roots, bool(np.isnan(vals).all())


def curve(a, thv, rl, rg, closure, jl_grid):
    pts = []                      # (jl, jg, U3, kind)
    refused = 0
    for jl in jl_grid:
        rts, ref = inner_roots(a, jl, thv, rl, rg, closure)
        if ref: refused += 1
        for r in rts:
            if isinstance(r, tuple): pts.append((jl, r[1], rl * jl + rg * r[1], 'jump'))
            else: pts.append((jl, r, rl * jl + rg * r, 'root'))
    return pts, refused


def count_recoveries(pts, u3_grid):
    """number of j_l with U3(j_l) = u3 along each branch (branches = sorted by jl, ordered by jg rank)"""
    from collections import defaultdict
    byjl = defaultdict(list)
    for jl, jg, u3, k in pts:
        if k == 'root': byjl[jl].append((jg, u3))
    jls = sorted(byjl); nb = max((len(v) for v in byjl.values()), default=0)
    counts = np.zeros(len(u3_grid), int)
    branches = []
    for b in range(nb):
        seq = [(jl, sorted(byjl[jl])[b][1]) for jl in jls if len(byjl[jl]) > b]
        branches.append(seq)
        for (x0, y0), (x1, y1) in zip(seq[:-1], seq[1:]):
            lo, hi = min(y0, y1), max(y0, y1)
            counts += ((u3_grid >= lo) & (u3_grid < hi)).astype(int)
    return counts, branches


def summarize(name, a, thv, rl, rg, closure, jl_grid, u3_grid):
    pts, refused = curve(a, thv, rl, rg, closure, jl_grid)
    counts, br = count_recoveries(pts, u3_grid)
    folds = []
    for seq in br:
        d = np.diff([y for _, y in seq]) / np.maximum(np.diff([x for x, _ in seq]), 1e-300)
        for i in range(1, len(d)):
            if d[i - 1] * d[i] < 0: folds.append(dict(jl=seq[i][0], U3=seq[i][1]))
    jumps = [dict(jl=p[0], jg=p[1]) for p in pts if p[3] == 'jump']
    def bands(v):
        out = []; cur = None
        for u, c in zip(u3_grid, counts):
            if cur is None or c != cur[2]:
                if cur: out.append(cur)
                cur = [u, u, int(c)]
            else: cur[1] = u
        if cur: out.append(cur)
        return [dict(U3_from=b[0], U3_to=b[1], n_roots=b[2]) for b in out]
    return dict(name=name, closure=closure, alpha=a, theta_from_vertical_deg=thv, rho_l=rl, rho_g=rg, n_points=len(pts),
                jl_refused=refused, folds=folds[:10], n_folds=len(folds), jumps=jumps[:10], bands=bands(counts),
                curve=[(p[0], p[1], p[2]) for p in pts if p[3] == 'root'])


res = {}
# 1. the 1071 fixture, three closures, dense j_l sampling around the liquid reversal
jl_fix = np.unique(np.concatenate([-np.logspace(-20, -0.7, 140), [0.0], np.logspace(-20, -0.3, 140), np.linspace(-0.2, 0.5, 71)]))
a, thv, rl, rg = FIX['alpha'], FIX['theta_v_deg'], FIX['rl'], FIX['rg']
u3_fix = np.unique(np.concatenate([np.linspace(-150.0, 450.0, 601), np.linspace(0.0, 3.0, 3001)]))
for cl in ('CHEXAL_PAPER', 'CHEXAL_PCLV', 'BENDIKSEN'):
    res['fixture_' + cl] = summarize('fixture 1071 (cell 94, A14_C2_CPL_N51, 64.494 s)', a, thv, rl, rg, cl, jl_fix, u3_fix)
    s = res['fixture_' + cl]
    print(cl, 'points', s['n_points'], 'refused jl', s['jl_refused'], 'folds', s['n_folds'], 'jumps', len(s['jumps']),
          'bands', [(round(b['U3_from'], 1), round(b['U3_to'], 1), b['n_roots']) for b in s['bands']][:8], flush=True)
# 2. map over (alpha, theta) for the two Chexal policies: U3 at the liquid reversal and multi-root bands
jl_map = np.unique(np.concatenate([-np.logspace(-20, -0.7, 60), [0.0], np.logspace(-20, -0.3, 60), np.linspace(-0.2, 0.5, 36)]))
grid = []
for thv in (0.0, 8.0, 16.85, 28.0, 45.0, 60.0, 75.0):
    for a in (0.05, 0.1, 0.2, 0.3, 0.43, 0.55, 0.65, 0.75):
        row = dict(theta_from_vertical_deg=thv, alpha=a)
        for cl in ('CHEXAL_PAPER', 'CHEXAL_PCLV'):
            pts, refused = curve(a, thv, rl, rg, cl, jl_map)
            r0 = [p for p in pts if p[0] == 0.0 and p[3] == 'root']
            ur = r0[0][2] if r0 else 1.0
            u3 = np.unique(np.concatenate([np.linspace(-150.0, 600.0, 751), ur * (1 + np.linspace(-1.0, 3.0, 4001))]))
            counts, br = count_recoveries(pts, u3)
            row[cl] = dict(U3_reversal=r0[0][2] if r0 else None, jl_refused=refused,
                           max_roots=int(counts.max()) if len(counts) else 0,
                           multi_root_width=float(np.sum(np.diff(u3)[(counts[:-1] > 1)])),
                           multi_root_U3_range=[float(u3[counts > 1].min()), float(u3[counts > 1].max())] if (counts > 1).any() else None,
                           no_root_below_reversal=bool(r0 and counts[u3 < r0[0][2] - 1].max(initial=0) == 0))
        grid.append(row)
        print('map', thv, a, row['CHEXAL_PAPER']['U3_reversal'], row['CHEXAL_PCLV']['max_roots'], row['CHEXAL_PCLV']['multi_root_width'], flush=True)
res['chexal_map'] = grid
# 3. Bendiksen analytic: alpha_c per branch and the Fr = 3.5 gap
th = np.radians(np.linspace(0, 90, 19)); v = math.sqrt(G * D); dr = rl - rg
bend = []
for t in th:
    c0l = 1.05 + 0.15 * math.sin(t)
    f = 3.5 * (1.2 - c0l) + (0.35 * math.sin(t) - (0.35 * math.sin(t) + 0.54 * math.cos(t)))
    bend.append(dict(theta_from_horizontal_deg=math.degrees(t), C0_low=c0l, alpha_c_low=rl / (dr * c0l), alpha_c_high=rl / (dr * 1.2),
                     jump_coeff=f, gap_U3_per_alpha=-dr * v * f, j_switch=3.5 * v,
                     gap_kind='no-root band (H jumps up)' if f < 0 else ('overlap' if f > 0 else 'continuous')))
res['bendiksen_analytic'] = bend
json.dump(res, open(os.path.join(OUT, 'recovery_maps.json'), 'w'), indent=1, default=float)
print('written', OUT)
