#!/usr/bin/env python3
"""R27.8 P3.4: perturbed initial state for the modal-transient check.

usage: r278_perturb_ic.py SS.u N_PIPE EPS OUT.u [WIDTH_CELLS=3]
U3 (mixture momentum) of the discrete steady state is multiplied by 1 + EPS exp(-((k - kJ)/W)^2), kJ = junction face
(between the last pipe cell and the first riser cell): the same localized momentum perturbation as the legacy initial
condition (scr/main.f90), written on the Newton steady state. U1 and U2 are unchanged, so neither phase inventory nor
any boundary condition changes. The file format is that of PRIMS_STEADY_NEWTON_OUT (one "U1 U2 U3" line per
physical cell, nondimensional).
"""
import math, sys


def main(src, npipe, eps, out, width=3.0):
    npipe, eps, width = int(npipe), float(eps), float(width)
    rows = [l.split() for l in open(src) if l.strip()]
    kj = npipe + 0.5   # 1-based cell centres: pipe 1..npipe, riser npipe+1..
    with open(out, 'w') as f:
        for k, r in enumerate(rows, start=1):
            u1, u2, u3 = (float(x) for x in r)
            u3 *= 1.0 + eps * math.exp(-((k - kj) / width) ** 2)
            f.write(f' {u1:.17E} {u2:.17E} {u3:.17E}\n')
    print(f'{out}: {len(rows)} cells, eps={eps:g}, width={width:g} cells around the junction')


if __name__ == '__main__':
    main(*sys.argv[1:])
