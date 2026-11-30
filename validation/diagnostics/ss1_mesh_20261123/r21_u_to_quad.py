"""Round 21 P0.5: write the exact value of a double-precision DELTA initial state (U1 = high + low word, U2, U3)
for the quadruple-precision build: 40 significant digits (every value, including the exact sum of the two U1
words, is representable in binary128 and is recovered exactly), low word 0.
usage: u_to_quad.py IN_U OUT_U"""
import sys
from decimal import Decimal, getcontext
getcontext().prec = 60
with open(sys.argv[2], 'w') as f:
    for l in open(sys.argv[1]):
        p = l.split()
        if not p:
            continue
        u1 = Decimal(float(p[0])) + (Decimal(float(p[3])) if len(p) > 3 else Decimal(0))
        f.write('%s %s %s 0.0\n' % (format(u1, '.39e'), format(Decimal(float(p[1])), '.39e'), format(Decimal(float(p[2])), '.39e')))
