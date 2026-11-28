#!/bin/bash
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; d=$RES/r26/runs/M26L_T3C11
grep -a -A1 'omega_rho,omega_u' $d/run_metadata.txt | tail -1
python3 - $d/last_rejected_state.dat "$(grep -a -m1 'omega_rho,omega_u' $d/run_metadata.txt | cut -d: -f2)" <<'EOF'
import sys, math
from scipy.optimize import brentq
vals = [float(x) for x in sys.argv[2].split()]
om_P, om_rho, om_u = vals[5], vals[6], vals[7]
print('omega_P %.1f omega_rho %.2f omega_u %.4f' % (om_P, om_rho, om_u))
L = [l.split() for l in open(sys.argv[1]) if l.strip() and not l.startswith('#')][1:]
PL0, CL, RG, T, g, D = 101325.0, 1498.0, 287.0, 292.95, 9.81, 0.05254
v = math.sqrt(g * D)
def coef(j, th, lin):
    fr = abs(j) / v; s, c = math.sin(th), math.cos(th)
    cl, ul = 1.05 + 0.15 * s, v * (0.35 * s + 0.54 * c); ch, uh = 1.2, 0.35 * v * s
    if lin and 3.495 < fr < 3.505:
        w = (fr - 3.495) / 0.01; return (1 - w) * cl + w * ch, (1 - w) * ul + w * uh
    return (cl, ul) if fr < 3.5 else (ch, uh)
for r in L:
    i = int(float(r[0]))
    if i not in (54, 55, 56, 58, 59, 60, 61, 62, 63): continue
    th = float(r[1])
    for tag, U in (('old', r[3:6]), ('trial', r[6:9])):
        U1, U2, U3 = (float(x) * om_rho for x in U[:2]) + (float(U[2]) * om_rho * om_u,) if False else (float(U[0]) * om_rho, float(U[1]) * om_rho, float(U[2]) * om_rho * om_u)
        f = lambda p: U1 / (997.05 + (p - PL0) / CL**2) + U2 / (p / (RG * T)) - 1
        p = brentq(f, 1e4, 1e7); rl = 997.05 + (p - PL0) / CL**2; rg = p / (RG * T); a = U2 / rg
        out = []
        for lin in (False, True):
            H = lambda j: rl * j - a * (rl - rg) * (coef(j, th, lin)[0] * j + coef(j, th, lin)[1]) - U3
            js = [x * 0.001 for x in range(-2000, 8001)]
            roots = [ (js[k] + js[k+1]) / 2 for k in range(len(js) - 1) if H(js[k]) * H(js[k+1]) < 0 ]
            out.append(roots)
        print(f"cell {i} {tag:5s} alpha {a:.4f} U3 {U3:8.3f} | STEP roots {[round(x/v,4) for x in out[0]]} Fr | LINEAR roots {[round(x/v,4) for x in out[1]]} Fr")
EOF
