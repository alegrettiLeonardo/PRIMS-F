#!/usr/bin/env python3
"""Write the physical-cell conservative state of a PRIMS-F checkpoint.dat as an
initial_u_file (one 'U1 U2 U3' line per physical cell, %.17e: bitwise round trip).
Usage: ckpt_to_u.py CHECKPOINT OUT_U"""
import sys
L = open(sys.argv[1]).read().split('\n')
h = L[1].split()
n, nd = int(h[0]), int(h[1])
rows = [l.split() for l in L[2:2 + n]]
with open(sys.argv[2], 'w') as f:
    for r in rows[nd:n - nd]:
        if len(r) > 7:   # u1_storage='DELTA' checkpoint (round 13): 4th column = low-order word of U1
            f.write('%.17e %.17e %.17e %.17e\n' % tuple(float(v) for v in r[4:8]))
            continue
        f.write('%.17e %.17e %.17e\n' % tuple(float(v) for v in r[4:7]))
print('cells', n - 2 * nd, 't_nd', h[5])
