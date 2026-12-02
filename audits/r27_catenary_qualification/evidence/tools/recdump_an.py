#!/usr/bin/env python3
import sys, math
for f in sys.argv[1:]:
    H = {}; SB = []; SW = []
    for l in open(f):
        t = l.split()
        if not t: continue
        if t[0] == 'sb': SB.append((int(t[2]), float(t[3]), float(t[4])))
        elif t[0] == 'sw': SW.append((int(t[2]), float(t[3]), float(t[4])))
        else: H[t[0]] = l.strip()
    print('#####', f.split('/')[-1])
    for k in ('tag', 'u', 'prim', 'solve_gas', 'bracket'): print(' ', H.get(k, '')[:330])
    par = H['par'].split()
    names = ['Cg','Cl','rho_l0','P_l0','D','AREA','EPS','G','MUL','MUG','sigma','njl','w_u','w_rho','tol','tola']
    vals = [float(x) for x in par[-16:]]; P = dict(zip(names, vals))
    vref = math.sqrt(P['G'] * P['D']) / P['w_u']   # nondimensional sqrt(gD)
    u = [float(x) for x in H['u'].split()[1:]]
    pr = [float(x) for x in H['prim'].split()[-4:]]; alpha, rhol, rhog = pr[0], pr[1], pr[2]
    sg = 'T' in H['solve_gas'].split()[1]
    for name, S in (('bracket scan', SB), ('wide scan', SW)):
        ok = [s for s in S if s[0] == 0]
        if not ok: print(f'  {name}: no evaluable point'); continue
        ch = [(ok[i][1], ok[i+1][1], ok[i][2], ok[i+1][2]) for i in range(len(ok)-1) if ok[i][2] * ok[i+1][2] <= 0]
        m = min(ok, key=lambda s: abs(s[2]))
        # Froude of each point: j = alpha ug + (1-alpha) ul with the velocity pair of the solver variable
        def fr(x):
            if sg: ug = x; ul = (u[2] - u[1]*x)/u[0]
            else: ul = x; ug = (u[2] - u[0]*x)/u[1]
            return abs(alpha*ug + (1-alpha)*ul)/vref
        fails = len(S) - len(ok)
        print(f'  {name}: {len(ok)} evaluable, {fails} refused; sign changes {len(ch)}; min|f| {abs(m[2]):.3e} at x={m[1]:.12g} (Fr_j {fr(m[1]):.6f})')
        for c in ch[:4]:
            print(f'    change in [{c[0]:.12g}, {c[1]:.12g}] f: {c[2]:.3e} -> {c[3]:.3e}; Fr_j {fr(c[0]):.6f} .. {fr(c[1]):.6f}')
        # slopes left/right of the change
        if ch:
            xs = [s[1] for s in ok]; fs = [s[2] for s in ok]
            i = next(k for k in range(len(ok)-1) if fs[k]*fs[k+1] <= 0)
            sl = [(fs[k+1]-fs[k])/(xs[k+1]-xs[k]) for k in range(max(0,i-3), min(len(ok)-1, i+4)) if xs[k+1] != xs[k]]
            print('    local slopes around the change: ' + ' '.join(f'{s:.3e}' for s in sl))
        # Froude range covered
        frs = [fr(s[1]) for s in ok]
        print(f'    Fr_j range of the scan {min(frs):.5f} .. {max(frs):.5f}')
