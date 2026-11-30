#!/usr/bin/env python3
"""R27.1 P3 - replay of the 8011 terminations (complex eigenvalues of the Roe path matrix in prepare_dissipation)
from the last accepted state (checkpoint.dat, text, 17 significant digits = exact IEEE doubles).
Independent of the solver: own reader, own EOS inversion, own velocity recovery, pencil of the symbolic derivation.
For every riser cell: p, alpha, j, u_l, u_g, Fr_j, branch, eps = dU3/dj / rho_l, alpha_c, eigenvalues, class.
For every riser face: 3-point Gauss-Legendre path matrix of dF/dU between the two cells (as calculate_roe_matrix).
usage: replay8011.py CHECKPOINT OUT_PREFIX [TGAS] [variant form] [blend]"""
import sys, os, math, csv, json
import numpy as np
from scipy.optimize import brentq
from scipy.linalg import eig
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import r271_closure as rc
from r271_closure import Variant, pencil, G, D

ck, outp = sys.argv[1], sys.argv[2]
TG = float(sys.argv[3]) if len(sys.argv) > 3 else 291.55
form = sys.argv[4] if len(sys.argv) > 4 else 'BBN'
blend = sys.argv[5] if len(sys.argv) > 5 else 'LINEAR'
rc.CGAS = math.sqrt(287.0 * TG)
var = Variant(form, blend)
L = open(ck).read().split('\n')
h = L[1].split()
nrow, ndum, npipe, step = int(h[0]), int(h[1]), int(h[2]), int(h[3])
tcur, dt, wt, wu, wrho, wP = [float(x) for x in h[5:11]]
rows = [[float(x) for x in l.split()] for l in L[2:2 + nrow]]
wmom = wrho * wu


def eos_inv(u1, u2):
    """p, alpha from U1 = (1-a) rho_l(p), U2 = a rho_g(p) (SI): U1/rho_l + U2/rho_g = 1 -> quadratic in p."""
    cl2, cg2 = rc.CL**2, rc.CGAS**2
    # rho_l = A + p/cl2, A = RL0 - P0/cl2 ; U1 p + U2 cg2 (A + p/cl2) = p (A + p/cl2)
    A = rc.RL0 - rc.P0 / cl2
    a_, b_, c_ = 1.0 / cl2, A - u1 - u2 * cg2 / cl2, -u2 * cg2 * A
    p = (-b_ + math.sqrt(b_ * b_ - 4 * a_ * c_)) / (2 * a_)
    return p, u2 * cg2 / p


def recover(u, th):
    p, a = eos_inv(u[0], u[1])
    rl, rg, _, _ = rc.eos(p)
    Hf = lambda j: rl * j - a * (rl - rg) * var.ug(j, th) - u[2]
    # all sign changes on a wide scan (uniqueness is reported, not assumed)
    js = np.linspace(-60.0, 60.0, 24001)
    hs = np.array([Hf(x) for x in js])
    idx = np.where(hs[:-1] * hs[1:] < 0)[0]
    roots = [brentq(Hf, js[k], js[k + 1], xtol=1e-14, rtol=1e-15) for k in idx]
    return p, a, roots


def amat(p, a, j, th):
    cd, ud, dg, kink = var.g(j, th)
    M, B = pencil(p, a, j, cd * j + ud, dg)
    return B @ np.linalg.inv(M), M, B, cd, ud, dg


cells = []
state = {}
for r in rows:
    i, s, th, w = int(r[0]), r[1], r[2], r[3]
    if not (th > 0 and ndum + npipe < i <= nrow - ndum):
        continue
    u = np.array([r[4] * wrho, r[5] * wrho, r[6] * wmom])
    if r[5] <= 0 or r[4] <= 0:
        continue
    p, a, roots = recover(u, th)
    if a <= 1e-9 or not roots:
        cells.append(dict(cell=i, theta_deg=math.degrees(th), p_Pa=p, alpha=a, nroots=len(roots))); continue
    j = min(roots, key=abs) if len(roots) > 1 else roots[0]
    A, M, B, cd, ud, dg = amat(p, a, j, th)
    rl, rg, _, _ = rc.eos(p)
    eps = (rl - a * (rl - rg) * dg) / rl
    lam = np.linalg.eigvals(A)
    ug = cd * j + ud
    ul = (j - a * ug) / (1 - a)
    ac = rl / ((rl - rg) * dg) if dg > 0 else float('inf')
    cells.append(dict(cell=i, theta_deg=math.degrees(th), p_Pa=p, alpha=a, nroots=len(roots), j=j, Fr_j=abs(j) / var.vref,
                      u_l=ul, u_g=ug, C0=cd, Ud=ud, dgdj=dg, eps=eps, alpha_c=ac, alpha_over_alpha_c=a / ac,
                      lam_re=sorted(lam.real.tolist()), lam_im_max=float(np.max(np.abs(lam.imag))),
                      cond_M=float(np.linalg.cond(M / np.abs(M).max(axis=1, keepdims=True))),
                      sv_min_M=float(np.linalg.svd(M / np.abs(M).max(axis=1, keepdims=True), compute_uv=False)[-1]),
                      complex=bool(np.max(np.abs(lam.imag)) > 1e-8 * max(1, np.max(np.abs(lam))))))
    state[i] = (u, th)
# faces: Gauss-Legendre 3 points on the conservative segment
gx = np.array([-math.sqrt(0.6), 0.0, math.sqrt(0.6)]) * 0.5 + 0.5
gw = np.array([5.0, 8.0, 5.0]) / 18.0
faces = []
ids = sorted(state)
for i in ids:
    if i + 1 not in state:
        continue
    (ua, tha), (ub, thb) = state[i], state[i + 1]
    Abar = np.zeros((3, 3)); nodes = []; ok = True
    for t, w in zip(gx, gw):
        ux = ua + t * (ub - ua); thx = tha + t * (thb - tha)
        p, a, roots = recover(ux, thx)
        if not roots:
            ok = False; nodes.append(dict(t=float(t), alpha=a, nroots=0)); continue
        j = min(roots, key=abs) if len(roots) > 1 else roots[0]
        A, M, B, cd, ud, dg = amat(p, a, j, thx)
        rl, rg, _, _ = rc.eos(p)
        lam = np.linalg.eigvals(A)
        nodes.append(dict(t=float(t), alpha=a, nroots=len(roots), Fr_j=abs(j) / var.vref, dgdj=dg,
                          eps=(rl - a * (rl - rg) * dg) / rl, node_complex=bool(np.max(np.abs(lam.imag)) > 1e-8 * max(1, np.max(np.abs(lam)))),
                          lam_abs_max=float(np.max(np.abs(lam)))))
        Abar += w * A
    f = dict(face=i, ok=ok, nodes=nodes)
    if ok:
        lam = np.linalg.eigvals(Abar)
        f.update(lam_re=sorted(lam.real.tolist()), lam_im_max=float(np.max(np.abs(lam.imag))),
                 complex=bool(np.max(np.abs(lam.imag)) > 1e-8 * max(1, np.max(np.abs(lam)))))
    faces.append(f)
res = dict(checkpoint=ck, time_s=tcur * wt, step=step, variant=var.name, cgas=rc.CGAS, cells=cells, faces=faces)
json.dump(res, open(outp + '.json', 'w'), indent=1)
cc = [c for c in cells if 'eps' in c]
print(f'{os.path.basename(os.path.dirname(ck))}: t = {tcur*wt:.5f} s, step {step}, riser two-phase cells {len(cc)}')
print(' cells with eps < 0 (alpha > alpha_c):', [(c['cell'], round(c['alpha'], 5), round(c['alpha_over_alpha_c'], 5), c['complex']) for c in cc if c['eps'] < 0])
print(' cells complex with eps > 0:', [c['cell'] for c in cc if c['complex'] and c['eps'] > 0])
top = sorted(cc, key=lambda c: -c['alpha_over_alpha_c'])[:6]
for c in top:
    print('  cell %d th %.1f alpha %.5f a/ac %.5f Fr %.4f dg/dj %.4f eps %+.3e ul %+.3f ug %+.3f lam %s im %.3e cond %.2e roots %d' % (
        c['cell'], c['theta_deg'], c['alpha'], c['alpha_over_alpha_c'], c['Fr_j'], c['dgdj'], c['eps'], c['u_l'], c['u_g'],
        ['%.2f' % x for x in c['lam_re']], c['lam_im_max'], c['cond_M'], c['nroots']))
print(' faces with complex path matrix:', [(f['face'], [round(n['alpha'], 4) for n in f['nodes']], [n.get('node_complex') for n in f['nodes']],
                                            '%.3e' % f['lam_im_max']) for f in faces if f.get('complex')])
print(' faces without recovery at a node:', [f['face'] for f in faces if not f['ok']])
print(' cells with several recovery roots:', [(c['cell'], c['nroots']) for c in cells if c.get('nroots', 1) > 1])
