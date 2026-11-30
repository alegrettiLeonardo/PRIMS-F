#!/usr/bin/env python3
"""Split a PRIMS-F last_rejected_state.dat into two initial_u_files (accepted Uold and the
rejected proposal Utrial), %.17e, physical cells in order.
Usage: rejected_to_u.py LAST_REJECTED_STATE OUT_OLD OUT_TRIAL"""
import sys
L = [l.split() for l in open(sys.argv[1]) if l.strip() and not l.startswith('#')]
hdr, rows = L[0], L[1:]
with open(sys.argv[2], 'w') as a, open(sys.argv[3], 'w') as b:
    for r in rows:
        x = [float(v) for v in r[3:9]]
        a.write('%.17e %.17e %.17e\n' % tuple(x[:3]))
        b.write('%.17e %.17e %.17e\n' % tuple(x[3:]))
print('cells', len(rows), 't_nd dt_nd norm code', hdr)
