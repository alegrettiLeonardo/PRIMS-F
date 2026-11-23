#!/usr/bin/env python3
"""Interpolate an initial_u_file from N to M cells per segment (uniform cells per
segment, mesh_ratio = 1), linearly in the normalized cell-centre coordinate of
each segment. Used ONLY as a starting guess for the discrete steady state of the
finer mesh: the steady state is then computed by the solver itself (backward
Euler, large dt, R(U) = 0 to tol_res), so the guess does not enter any result.
Usage: prolong_u.py U_IN N_IN M_OUT U_OUT"""
import sys
import numpy as np
u = np.loadtxt(sys.argv[1]); n = int(sys.argv[2]); m = int(sys.argv[3])
assert u.shape == (2 * n, 3)
xi = (np.arange(n) + 0.5) / n
xo = (np.arange(m) + 0.5) / m
out = []
for seg in (u[:n], u[n:]):
    out.append(np.stack([np.interp(xo, xi, seg[:, k]) for k in range(3)], 1))
np.savetxt(sys.argv[4], np.concatenate(out), fmt='%.17e')
print('cells in', 2 * n, 'out', 2 * m)
