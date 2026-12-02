#!/usr/bin/env python3
"""R27.1 P3 - admissibility maps of the riser drift-flux system for every Bendiksen-family variant.
For each (variant, theta, alpha, Fr signed) at pressure p: eps = dU3/dj / rho_l, eigenvalues of the pencil (B, M),
class, phase velocities; per (variant, theta, alpha): monotonicity of the recovery H(j) (number of roots, gap).
usage: hyp_map.py OUTDIR [p_Pa]"""
import sys, math, json, csv, os
import numpy as np
from scipy.linalg import eig
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from r271_closure import Variant, pencil, eos, G, D

out = sys.argv[1]; os.makedirs(out, exist_ok=True)
P = float(sys.argv[2]) if len(sys.argv) > 2 else 2.0e5
THETAS = [2.334, 10.0, 30.0, 37.5, 45.0, 60.0, 70.0]
ALPHAS = np.linspace(0.01, 0.99, 99)
FRS = np.linspace(-6.0, 8.0, 281) + 1.7e-4          # offset: never exactly on a switch
VARS = [Variant(f, b) for f in ('BBN', 'BBN_SIN2', 'B1984') for b in ('STEP', 'LINEAR', 'WLINEAR', 'SMOOTH', 'VBHERM')]
VARS.append(Variant('B1984', 'SMOOTH', downflow='B1984'))
CLS = ['STRICTLY_HYPERBOLIC', 'HYPERBOLIC', 'DEFECTIVE', 'NON_HYPERBOLIC', 'SINGULAR_TRANSFORMATION', 'ILL_CONDITIONED']
rl, rg, kl, kg = eos(P)
vref = math.sqrt(G * D)


def fr_turn(thdeg):
    """bubble turning Froude number in liquid down-flow (Bendiksen 1984 Table 1, D = 2.42 cm: interval limits)."""
    xs, ys = [0.0, 2.0, 5.0, 15.0, 30.0], [1.0, 1.4, 2.6, 4.9, 4.5]
    return float(np.interp(thdeg, xs, ys))


def classify(M, B):
    # scaled pencil (rows by density/momentum scales) for the conditioning figure
    w, vr = eig(B, M)
    if not np.all(np.isfinite(w)):
        return 4, w, np.inf
    sc = max(1.0, np.max(np.abs(w)))
    if np.max(np.abs(w.imag)) > 1e-8 * sc:
        return 3, w, np.inf
    wr = np.sort(w.real)
    vr = vr / np.linalg.norm(vr, axis=0)
    cv = np.linalg.cond(vr)
    gap = np.min(np.diff(wr)) / sc
    if gap < 1e-9:
        return (2 if cv > 1e10 else 1), w, cv
    if cv > 1e6:
        return 5, w, cv
    return 0, w, cv


summary = []
rows_h = []
for var in VARS:
    cls = np.zeros((len(THETAS), len(ALPHAS), len(FRS)), dtype=np.int8)
    epsm = np.zeros_like(cls, dtype=float)
    cmax = np.zeros_like(epsm)          # max |lambda| (acoustic speed scale)
    lam2 = np.zeros_like(epsm)          # middle eigenvalue - u_g
    dom = np.zeros_like(cls)            # bit 1: down-flow beyond the measured range; bit 2: u_l < 0 < u_g with j > 0
    for it, thd in enumerate(THETAS):
        th = math.radians(thd)
        for jf, fr in enumerate(FRS):
            j = fr * vref
            cd, ud, dg, kink = var.g(j, th)
            ug = cd * j + ud
            for ia, a in enumerate(ALPHAS):
                M, B = pencil(P, a, j, ug, dg)
                e = (rl - a * (rl - rg) * dg) / rl
                epsm[it, ia, jf] = e
                if abs(e) < 1e-7:
                    cls[it, ia, jf] = 4; continue
                c, w, cv = classify(M, B)
                cls[it, ia, jf] = c
                cmax[it, ia, jf] = np.max(np.abs(w))
                if c != 3:
                    lam2[it, ia, jf] = np.sort(w.real)[1] - ug
                ul = (j - a * ug) / (1 - a)
                d = 0
                if j < 0 and (thd > 30.0 or abs(fr) > fr_turn(thd)):
                    d |= 1
                if j > 0 and ul < 0 < ug:
                    d |= 2
                dom[it, ia, jf] = d
        # recovery H(j) = rl j - a (rl - rg) g(j): monotonicity / number of roots / gap
        jj = np.linspace(-8.0, 10.0, 36001) * vref
        gg = np.array([var.ug(x, th) for x in jj])
        for a in (0.1, 0.3, 0.5, 0.7, 0.8, 0.9):
            H = rl * jj - a * (rl - rg) * gg
            dH = np.diff(H)
            # jumps: |dH| much larger than the local smooth increment
            base = rl * (jj[1] - jj[0])
            jump_up = dH[dH > 50 * base]; jump_dn = dH[dH < -50 * base]
            smooth = dH[np.abs(dH) <= 50 * base]
            nonmono = int(np.sum(smooth < 0))
            # number of roots for any U3: 1 + 2 x (number of monotonicity reversals) upper bound; count by level scan
            levels = np.linspace(H.min(), H.max(), 2001)[1:-1]
            nroot = np.empty(levels.size, dtype=int)
            for k0 in range(0, levels.size, 100):       # chunked: bounded memory
                s = np.sign(H[None, :] - levels[k0:k0 + 100, None]).astype(np.int8)
                nroot[k0:k0 + 100] = np.sum(s[:, 1:] * s[:, :-1] < 0, axis=1)
            # a crossing through an upward jump is not a root: subtract it
            rows_h.append(dict(variant=var.name, theta=thd, alpha=a, min_dH_over_rl_dj=float(smooth.min() / base),
                               nonmonotone_cells=nonmono, max_sign_changes=int(nroot.max()), min_sign_changes=int(nroot.min()),
                               gap_no_root_kg_m2s=float(jump_up.sum()) if jump_up.size else 0.0,
                               overlap_kg_m2s=float(-jump_dn.sum()) if jump_dn.size else 0.0))
    np.savez_compressed(os.path.join(out, f'map_{var.name.replace("/", "_")}.npz'), cls=cls, eps=epsm, cmax=cmax, lam2=lam2,
                        dom=dom, thetas=THETAS, alphas=ALPHAS, frs=FRS, p=P)
    tot = cls.size
    row = dict(variant=var.name, p_Pa=P)
    for k, nm in enumerate(CLS):
        row[nm] = int(np.sum(cls == k))
    up = FRS > 0
    row['nonhyp_fraction_upflow'] = float(np.mean(cls[:, :, up] == 3))
    row['nonhyp_fraction_downflow'] = float(np.mean(cls[:, :, ~up] == 3))
    nh = cls == 3
    # is NON_HYPERBOLIC exactly the set eps < 0 ?
    row['nonhyp_with_eps_pos'] = int(np.sum(nh & (epsm > 0)))
    row['hyp_with_eps_neg'] = int(np.sum((cls != 3) & (cls != 4) & (epsm < 0)))
    row['min_alpha_nonhyp'] = float(ALPHAS[np.where(nh.any(axis=(0, 2)))[0][0]]) if nh.any() else None
    row['max_abs_lam2_minus_ug'] = float(np.max(np.abs(lam2[~nh])))
    row['max_acoustic_speed_hyp'] = float(np.max(cmax[~nh & (cls != 4)]))
    row['min_acoustic_speed_hyp'] = float(np.min(cmax[~nh & (cls != 4)]))
    summary.append(row)
    print(row, flush=True)
with open(os.path.join(out, 'map_summary.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(summary[0].keys())); w.writeheader(); w.writerows(summary)
with open(os.path.join(out, 'recovery_monotonicity.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(rows_h[0].keys())); w.writeheader(); w.writerows(rows_h)
print('done')
