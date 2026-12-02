#!/usr/bin/env python3
"""Summarize a t1fail dump: inputs, primitive reading, line search, residual landscape per scan scale."""
import sys, math
f = sys.argv[1]
H = {}; LS = []; SC = {}
for line in open(f):
    t = line.split()
    if not t: continue
    k = t[0]
    if k == 'ls':
        LS.append((int(t[1]), int(t[2]), [float(x) for x in t[3:]]))
    elif k == 'sc':
        ks, i1, i2, cd = map(int, t[1:5]); v = [float(x) for x in t[5:]]
        SC.setdefault(ks, []).append((i1, i2, cd, v))
    else:
        H[k] = line.strip()
for k in ('status', 'z', 'x', 'y', 'th', 'q', 'rr', 'sc2', 'jm', 'ds', 'sv', 'it', 'o', 'scales'):
    if k in H: print(H[k][:400])
print('--- line search (k, code, r1/sc, r2/sc, q1, q2, fail[side,code,u2])')
for k, cd, v in LS[:12] + LS[-3:]:
    print(f'{k:3d} {cd:4d} ' + ' '.join(f'{x: .6e}' for x in v[:7]))
for ks in sorted(SC):
    pts = SC[ks]
    ok = [p for p in pts if p[2] == 0]
    bad = [p for p in pts if p[2] != 0]
    codes = {}
    for p in bad:
        key = (p[2], tuple(p[3][-3:-1]) if len(p[3]) >= 3 else None)
        codes[key] = codes.get(key, 0) + 1
    print(f'--- scan {ks}: {len(ok)} evaluated, {len(bad)} failed; failure (code,(side,code)) counts: {dict(list(codes.items())[:6])}')
    if ok:
        nr = [max(abs(p[3][0]), abs(p[3][1])) for p in ok]
        m = min(range(len(ok)), key=lambda i: nr[i])
        p = ok[m]
        print(f'    min |r|/sc = {nr[m]:.3e} at (i1,i2)=({p[0]},{p[1]}); r = {p[3][0]:.3e} {p[3][1]:.3e}')
        # sign structure of r1, r2 over the grid
        s1 = sum(1 for p in ok if p[3][0] > 0); s2 = sum(1 for p in ok if p[3][1] > 0)
        print(f'    r1>0 in {s1}/{len(ok)}, r2>0 in {s2}/{len(ok)}')
        c = [p for p in ok if p[0] == 0 and p[1] == 0]
        if c: print(f'    centre r = {c[0][3][0]:.6e} {c[0][3][1]:.6e}  o(1:8) = ' + ' '.join(f'{x:.6e}' for x in c[0][3][4:12]))
        # 1-D cuts through the centre
        for axis in (0, 1):
            cut = sorted([p for p in ok if (p[1] == 0 if axis == 0 else p[0] == 0)], key=lambda p: p[axis])
            sel = cut[::6]
            print(f'    cut along q{axis+1}: ' + ' | '.join(f'{p[axis]:+d}:{p[3][0]:.2e},{p[3][1]:.2e}' for p in sel))
