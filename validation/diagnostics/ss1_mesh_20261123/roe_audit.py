#!/usr/bin/env python3
"""Round 11 P0.3: independent high-precision check of the Roe dissipation of every regular face.

Usage: roe_audit.py AUDIT.csv OUT.json   (AUDIT.csv from PRIMS_ROE_AUDIT_OUT)

Per face (junction faces excluded: the T1 face has its own Riemann solver):
 * eigenvalues of the path Roe matrix A at 50 digits: max |Im(lambda)|/max|lambda| (hyperbolicity);
 * |A|_ref = R |Lambda| R^-1 at 50 digits versus the solver's |A| (roe_absA_from_A):
   relative Frobenius error;
 * column-scaled condition number of R (2-norm, singular values at 50 digits);
 * secant defect |A dU - dF| / |dF| of the path average (information only: the solver
   documents that no exact secant is claimed when geometry varies along the path).
"""
import csv, json, sys
import mpmath as mp

mp.mp.dps = 50


def main():
    src, out = sys.argv[1], sys.argv[2]
    rows = [r for r in csv.DictReader(open(src)) if r['status'] == '0' and r['junction'] == '0']
    res = []
    for r in rows:
        A = mp.matrix(3, 3); Dm = mp.matrix(3, 3)
        for j in range(3):
            for i in range(3):
                A[i, j] = mp.mpf(r['A%d%d' % (i + 1, j + 1)]); Dm[i, j] = mp.mpf(r['D%d%d' % (i + 1, j + 1)])
        E, ER = mp.eig(A)
        lam = [complex(e) for e in E]
        lmax = max(abs(l) for l in lam)
        imag = max(abs(l.imag) for l in lam) / lmax
        Lam = mp.diag([abs(mp.re(e)) for e in E])
        ER_r = mp.matrix([[mp.re(ER[i, j]) for j in range(3)] for i in range(3)])
        absA = ER_r * Lam * mp.inverse(ER_r)
        err = mp.mnorm(absA - Dm, 'f') / mp.mnorm(absA, 'f')
        Rs = mp.matrix(3, 3)
        for j in range(3):
            n = mp.sqrt(sum(ER_r[i, j] ** 2 for i in range(3)))
            for i in range(3):
                Rs[i, j] = ER_r[i, j] / n
        sv = mp.svd_r(Rs, compute_uv=False)
        cond = max(sv) / min(sv)
        UL = mp.matrix([mp.mpf(r['UL%d' % k]) for k in (1, 2, 3)]); UR = mp.matrix([mp.mpf(r['UR%d' % k]) for k in (1, 2, 3)])
        FL = mp.matrix([mp.mpf(r['FL%d' % k]) for k in (1, 2, 3)]); FR = mp.matrix([mp.mpf(r['FR%d' % k]) for k in (1, 2, 3)])
        dF = FR - FL
        sec = mp.norm(A * (UR - UL) - dF) / max(mp.norm(dF), mp.mpf('1e-300'))
        res.append(dict(face=int(r['face']), U2_min=float(min(UL[1], UR[1])), lam=[l.real for l in lam], imag_rel=float(imag),
                        absA_err=float(err), cond_R=float(cond), secant_defect=float(sec), same_theta=r['theta_l'] == r['theta_r']))
    summ = dict(faces=len(res), max_imag_rel=max(e['imag_rel'] for e in res), max_absA_err=max(e['absA_err'] for e in res),
                max_cond_R=max(e['cond_R'] for e in res),
                max_secant_same_theta=max((e['secant_defect'] for e in res if e['same_theta']), default=None),
                max_secant_bend=max((e['secant_defect'] for e in res if not e['same_theta']), default=None))
    tiny = [e for e in res if e['U2_min'] < 1e-12]
    if tiny:
        summ.update(near_single_phase_faces=len(tiny), max_absA_err_near_single_phase=max(e['absA_err'] for e in tiny),
                    max_cond_R_near_single_phase=max(e['cond_R'] for e in tiny), min_U2=min(e['U2_min'] for e in tiny))
    json.dump(dict(summary=summ, faces=res), open(out, 'w'), indent=1)
    print(json.dumps(summ, indent=1))


if __name__ == '__main__':
    main()
