#!/usr/bin/env python3
"""Spectrum of the semi-discrete linearization dU/dt = L(U) written by
PRIMS_LINEARIZATION_OUT (scr/main.f90, write_semidiscrete_linearization).

Usage: linear_spectrum.py OUT.json LIN_Nxx.bin [LIN_Nyy.bin ...]

For each file: steadiness ||L(U_ss)|| (scaled as the solver), the eigenvalues of
J_LAG and J_FULL in dimensional units (1/s; lambda_nd / omega_t), the rightmost
ones with frequency f = Im/(2 pi) and period, and the localisation (share of the
eigenvector energy in pipe / riser, scaled by the solver's component scales).
A discrete eigenvalue with Re > 0 shows that the DISCRETE steady state is
linearly unstable; it is not by itself a proof of instability of the continuum.
"""
import json
import sys
import numpy as np


def read(path):
    with open(path, 'rb') as f:
        n, nd, npipe = np.fromfile(f, dtype=np.int32, count=3)
        om_t, om_u, lr = np.fromfile(f, dtype=np.float64, count=3)
        theta, width = (np.fromfile(f, dtype=np.float64, count=n) for _ in range(2))
        U = np.stack([np.fromfile(f, dtype=np.float64, count=n) for _ in range(3)], 1)
        L = np.stack([np.fromfile(f, dtype=np.float64, count=n) for _ in range(3)], 1)
        m = 3 * n
        jlag = np.fromfile(f, dtype=np.float64, count=m * m).reshape(m, m, order='F')
        jfull = np.fromfile(f, dtype=np.float64, count=m * m).reshape(m, m, order='F')
        rest = f.read()
    assert not rest, 'trailing bytes'
    return dict(n=int(n), npipe=int(npipe), omega_t=om_t, omega_u=om_u, Lr=lr, theta=theta, width=width,
                U=U, L=L, JLAG=jlag, JFULL=jfull)


def analyse(d, key, k=8):
    J = d[key]
    w, V = np.linalg.eig(J)
    lam = w / d['omega_t']
    order = np.argsort(-lam.real)
    sc = np.concatenate([[max(u[0], 1e-3), max(u[1], 1e-7), max(abs(u[2]), 1.0)] for u in d['U']])
    out = []
    seen = 0
    for i in order:
        if lam[i].imag < -1e-12:  # report each conjugate pair once
            continue
        v = V[:, i] / sc
        e = np.abs(v) ** 2
        e /= e.sum()
        pipe = float(e[:3 * d['npipe']].sum())
        out.append(dict(re_1_s=float(lam[i].real), im_1_s=float(lam[i].imag),
                        freq_hz=float(abs(lam[i].imag) / (2 * np.pi)),
                        period_s=(float(2 * np.pi / abs(lam[i].imag)) if abs(lam[i].imag) > 1e-14 else None),
                        energy_pipe=pipe, energy_riser=1 - pipe))
        seen += 1
        if seen >= k:
            break
    return dict(n_unstable=int((lam.real > 0).sum()), max_re_1_s=float(lam.real.max()),
                min_re_1_s=float(lam.real.min()), rightmost=out)


def main():
    out = sys.argv[1]
    res = {}
    for p in sys.argv[2:]:
        d = read(p)
        sc = np.stack([np.maximum(d['U'][:, 0], 1e-3), np.maximum(d['U'][:, 1], 1e-7),
                       np.maximum(np.abs(d['U'][:, 2]), 1.0)], 1)
        r = dict(cells=d['n'], pipe_cells=d['npipe'], omega_t_s=d['omega_t'],
                 steadiness_max_scaled_L=float(np.max(np.abs(d['L']) / sc)),
                 lag_vs_full_rel=float(np.linalg.norm(d['JLAG'] - d['JFULL']) / np.linalg.norm(d['JFULL'])))
        for key in ('JLAG', 'JFULL'):
            r[key] = analyse(d, key)
        res[p] = r
        print(f"== {p}: cells={d['n']} steadiness max|L|/scale={r['steadiness_max_scaled_L']:.2e} "
              f"||JLAG-JFULL||/||JFULL||={r['lag_vs_full_rel']:.2e}")
        for key in ('JLAG', 'JFULL'):
            a = r[key]
            print(f"  {key}: unstable eigenvalues={a['n_unstable']} max Re={a['max_re_1_s']:.4e} 1/s")
            for e in a['rightmost'][:6]:
                per = f"{e['period_s']:.2f}" if e['period_s'] else 'inf'
                print(f"     Re={e['re_1_s']:+.4e}  Im={e['im_1_s']:.4e}  T={per:>8s} s  pipe/riser energy={e['energy_pipe']:.2f}/{e['energy_riser']:.2f}")
    json.dump(res, open(out, 'w'), indent=1)


if __name__ == '__main__':
    main()
