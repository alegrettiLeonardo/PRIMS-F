"""Round 22 (P1.5): independent 60-digit reference of the eigenvectors and of |A| for the matrices dumped by
tests/test_structured_gas_row.f90 (PRIMS_SGR_DUMP=<file>).

The double matrix A is taken as exact. mpmath (60 digits) gives its eigenvalues; each eigenvector is the cross
product of two rows of (A - lambda I) (exact null vector of a rank-2 matrix, component-wise accurate), scaled to
the liquid/momentum components of the double vector. Reported, per gas level: the relative error of the gas
component of the two acoustic eigenvectors and of the off-diagonal gas-row entries of |A| = R |Lambda| R^-1,
for LAPACK and for eigen_gas_row='STRUCTURED'.

usage: r22_eigen_reference.py DUMP OUT.json
"""
import json
import sys

import mpmath as mp

mp.mp.dps = 60


def null_vector(M):
    best = None
    for a, b in ((0, 1), (0, 2), (1, 2)):
        r1, r2 = M[a, :], M[b, :]
        c = mp.matrix([r1[1] * r2[2] - r1[2] * r2[1], r1[2] * r2[0] - r1[0] * r2[2], r1[0] * r2[1] - r1[1] * r2[0]])
        n = mp.sqrt(sum(x * x for x in c))
        if best is None or n > best[0]:
            best = (n, c)
    return best[1] / best[0]


def main():
    dump, out = sys.argv[1:3]
    rows = []
    for line in open(dump):
        if line.startswith('#'):
            continue
        w = line.split()
        lev, prs, vel = float(w[0]), float(w[1]), float(w[2])
        x = [mp.mpf(t) for t in w[3:]]
        A = mp.matrix(3, 3)
        for i in range(3):
            for j in range(3):
                A[i, j] = x[3 * i + j]
        lam_d = [float(t) for t in x[9:12]]
        Rl = [[float(x[12 + 3 * i + j]) for j in range(3)] for i in range(3)]
        Rs = [[float(x[21 + 3 * i + j]) for j in range(3)] for i in range(3)]
        absl = [[float(x[30 + 3 * i + j]) for j in range(3)] for i in range(3)]
        abss = [[float(x[39 + 3 * i + j]) for j in range(3)] for i in range(3)]
        E, _ = mp.eig(A)
        E = [mp.re(e) for e in E]
        # refine each eigenvalue by Newton on the characteristic polynomial (60 digits)
        I3 = mp.eye(3)
        lam = []
        for e in E:
            z = e
            for _ in range(8):
                f = mp.det(A - z * I3)
                h = mp.mpf(10) ** (-30) * max(1, abs(z))
                d = (mp.det(A - (z + h) * I3) - mp.det(A - (z - h) * I3)) / (2 * h)
                z = z - f / d
            lam.append(z)
        R = mp.matrix(3, 3)
        order = []
        for k in range(3):
            j = min(range(3), key=lambda q: abs(lam[q] - lam_d[k]))
            order.append(j)
            v = null_vector(A - lam[j] * I3)
            # same scaling as the double vector: match the largest of the liquid/momentum components
            ref = 0 if abs(Rl[0][k]) >= abs(Rl[2][k]) else 2
            v = v * (mp.mpf(Rl[ref][k]) / v[ref])
            for i in range(3):
                R[i, k] = v[i]
        kv = min(range(3), key=lambda q: abs(lam_d[q] - float(A[1, 1])))
        L = R ** -1
        absA = R * mp.diag([abs(lam[order[k]]) for k in range(3)]) * L
        e_l = e_s = 0.0
        for k in range(3):
            if k == kv:
                continue
            ex = R[1, k]
            if ex != 0:
                e_l = max(e_l, float(abs(mp.mpf(Rl[1][k]) - ex) / abs(ex)))
                e_s = max(e_s, float(abs(mp.mpf(Rs[1][k]) - ex) / abs(ex)))
        a_l = a_s = 0.0
        for j in (0, 2):
            ex = absA[1, j]
            if ex != 0:
                a_l = max(a_l, float(abs(mp.mpf(absl[1][j]) - ex) / abs(ex)))
                a_s = max(a_s, float(abs(mp.mpf(abss[1][j]) - ex) / abs(ex)))
        oth_l = oth_s = 0.0
        for i in (0, 2):
            for j in range(3):
                ex = absA[i, j]
                sc = max(abs(absA[i, q]) for q in range(3))
                oth_l = max(oth_l, float(abs(mp.mpf(absl[i][j]) - ex) / sc))
                oth_s = max(oth_s, float(abs(mp.mpf(abss[i][j]) - ex) / sc))
        d22_l = float(abs(mp.mpf(absl[1][1]) - absA[1, 1]) / abs(absA[1, 1]))
        d22_s = float(abs(mp.mpf(abss[1][1]) - absA[1, 1]) / abs(absA[1, 1]))
        rows.append(dict(level=lev, pressure=prs, velocity=vel, r2_rel_err_lapack=e_l, r2_rel_err_structured=e_s,
                         absA_gas_row_rel_err_lapack=a_l, absA_gas_row_rel_err_structured=a_s,
                         absA_other_rows_err_lapack=oth_l, absA_other_rows_err_structured=oth_s,
                         absA22_rel_err_lapack=d22_l, absA22_rel_err_structured=d22_s))
    levels = sorted({r['level'] for r in rows})
    summ = []
    for lv in levels:
        g = [r for r in rows if r['level'] == lv]
        summ.append({'level': lv, 'states': len(g), **{k: max(r[k] for r in g) for k in g[0] if k.endswith('lapack') or k.endswith('structured')}})
    json.dump({'digits': mp.mp.dps, 'states': len(rows), 'per_level_max': summ, 'rows': rows}, open(out, 'w'), indent=1)
    print('level      r2 LAPACK   r2 STRUCT   |A|gas LAPACK  |A|gas STRUCT  other rows L/S        |A|22 L/S')
    for s in summ:
        print('%8.1e  %10.3e  %10.3e  %12.3e  %12.3e   %9.2e %9.2e   %9.2e %9.2e' % (
            s['level'], s['r2_rel_err_lapack'], s['r2_rel_err_structured'], s['absA_gas_row_rel_err_lapack'],
            s['absA_gas_row_rel_err_structured'], s['absA_other_rows_err_lapack'], s['absA_other_rows_err_structured'],
            s['absA22_rel_err_lapack'], s['absA22_rel_err_structured']))


main()
