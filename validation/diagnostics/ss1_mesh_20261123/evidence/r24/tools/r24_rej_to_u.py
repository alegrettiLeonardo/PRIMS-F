#!/usr/bin/env python3
"""rejected_to_u.py with the Fortran 3-digit exponent without 'E' (e.g. 3.15-292) accepted.
Usage: r24_rej_to_u.py LAST_REJECTED_STATE OUT_OLD OUT_TRIAL"""
import re, sys


def ff(s):
    try:
        return float(s)
    except ValueError:
        m = re.fullmatch(r'([+-]?\d*\.?\d+)([+-]\d{3})', s.strip())
        if not m:
            raise
        return float(m.group(1) + 'e' + m.group(2))


L = [l.split() for l in open(sys.argv[1]) if l.strip() and not l.startswith('#')]
hdr, rows = L[0], L[1:]
with open(sys.argv[2], 'w') as a, open(sys.argv[3], 'w') as b:
    for r in rows:
        x = [ff(v) for v in r[3:9]]
        a.write('%.17e %.17e %.17e\n' % tuple(x[:3]))
        b.write('%.17e %.17e %.17e\n' % tuple(x[3:]))
print('cells', len(rows), 't_nd dt_nd norm code', hdr)
