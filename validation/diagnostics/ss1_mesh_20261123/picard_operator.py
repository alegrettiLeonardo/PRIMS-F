#!/usr/bin/env python3
"""Round 13 P0.3: iteration matrix of the Picard dissipation update.

Reads the dump of PRIMS_PICARD_OPERATOR_OUT (J_lag blocks and G = (dR/dD)(dD/dU) at one state,
for one dt) and evaluates B(dt) = -J_lag(dt)^{-1} G(dt) for a list of time steps.

The residual of assemble() is dt-scaled: R = U - U_old + dt*(flux differences - sources), so
J_lag = I + dt*L and G = dt*G1 with L and G1 independent of dt. Both are recovered from the
dump and B is re-evaluated for every requested dt without another solver call.

Reported per dt: spectral radius rho(B), ||B||_2, ||B|| in the solver's scaled max norm,
cond_2(J_lag), cond_2 of the eigenvector matrix of B and Henrici's departure from normality.

Usage: picard_operator.py DUMP.csv U_STATE.txt OUT.json dt_s [dt_s ...]
"""
import json
import sys

import numpy as np


def load(path):
    hdr = open(path).readline()
    n = int(hdr.split('np=')[1].split()[0])
    dt = float(hdr.split('dt_nd=')[1].split()[0])
    wt = float(hdr.split('omega_t=')[1].split()[0])
    J = np.zeros((3 * n, 3 * n))
    G = np.zeros((3 * n, 3 * n))
    bad, outside = [], 0.0
    for line in open(path):
        p = line.strip().split(',')
        if p[0] == 'J':
            row = int(p[1]) - 1
            blk = np.array([float(v) for v in p[3:12]]).reshape(3, 3, order='F')
            col = row + {'A': -1, 'B': 0, 'C': 1}[p[2]]
            if 0 <= col < n:
                J[3 * row:3 * row + 3, 3 * col:3 * col + 3] = blk
        elif p[0] == 'G':
            j, k, st = int(p[1]) - 1, int(p[2]) - 1, int(p[4])
            if st != 0:
                bad.append((j + 1, k + 1, st))
                continue
            g = np.array([float(v) for v in p[5:14]]).reshape(3, 3, order='F')   # columns: rows j-1, j, j+1
            for off in (-1, 0, 1):
                if 0 <= j + off < n:
                    G[3 * (j + off):3 * (j + off) + 3, 3 * j + k] = g[:, off + 1]
            outside = max(outside, float(p[14]))
    return n, dt, wt, J, G, bad, outside


def main(argv):
    dump, ufile, out, *dts = argv
    n, dt0, wt, J0, G0, bad, outside = load(dump)
    L = (J0 - np.eye(3 * n)) / dt0
    G1 = G0 / dt0
    U = np.loadtxt(ufile)[:n]
    scale = np.column_stack([np.maximum(U[:, 0], 1e-3), np.maximum(U[:, 1], 1e-7), np.maximum(np.abs(U[:, 2]), 1.0)]).ravel()
    res = {'cells': n, 'dt_dump_nd': dt0, 'omega_t_s': wt, 'failed_columns': bad, 'G_outside_band_max': outside,
           'norm_G1_2': float(np.linalg.norm(G1, 2)), 'norm_L_2': float(np.linalg.norm(L, 2)), 'by_dt': []}
    for d in dts:
        dtn = float(d) / wt
        Jd = np.eye(3 * n) + dtn * L
        B = -np.linalg.solve(Jd, dtn * G1)
        w, V = np.linalg.eig(B)
        rho = float(np.max(np.abs(w)))
        Bs = B * scale[None, :] / scale[:, None]
        fro = np.linalg.norm(B, 'fro')
        hen = float(np.sqrt(np.linalg.norm(B @ B.T - B.T @ B, 'fro')) / fro) if fro > 0 else 0.0
        res['by_dt'].append({'dt_s': float(d), 'dt_nd': dtn, 'rho_B': rho, 'norm2_B': float(np.linalg.norm(B, 2)),
                             'norm_scaled_inf_B': float(np.max(np.sum(np.abs(Bs), axis=1))),
                             'cond2_J_lag': float(np.linalg.cond(Jd)), 'cond2_eigvec_B': float(np.linalg.cond(V)),
                             'henrici_departure': hen,
                             'leading_eigs': [[float(z.real), float(z.imag)] for z in w[np.argsort(-np.abs(w))[:4]]]})
        print('dt %.3e s: rho(B) %.3e  ||B||_2 %.3e  ||B||_scaled %.3e  cond(J) %.2e  cond(V) %.2e' % (
            float(d), rho, res['by_dt'][-1]['norm2_B'], res['by_dt'][-1]['norm_scaled_inf_B'],
            res['by_dt'][-1]['cond2_J_lag'], res['by_dt'][-1]['cond2_eigvec_B']))
    json.dump(res, open(out, 'w'), indent=1)


if __name__ == '__main__':
    main(sys.argv[1:])
