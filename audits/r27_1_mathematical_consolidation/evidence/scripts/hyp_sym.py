#!/usr/bin/env python3
"""R27.1 P3 - symbolic derivation of the characteristic structure of the PRIMS-F riser model.

Model (Burr; BBN 2010 with inertia kept): two phase masses + mixture momentum, drift-flux closure
    U = ((1-a) rl, a rg, (1-a) rl ul + a rg ug),  F = ((1-a) rl ul, a rg ug, (1-a) rl ul^2 + a rg ug^2 + p)
    ug = g(p, a, j),  j = (1-a) ul + a ug,  rl = rl(p), rg = rg(p).
Primitive set W = (p, a, j).  M = dU/dW, B = dF/dW, characteristic polynomial P(lam) = det(B - lam M).
The closure g is kept GENERAL (any dependence on p, a, j); Zuber-Findlay/Bendiksen is g = C0 j + Ud."""
import sympy as sp

p, a, j, lam = sp.symbols('p alpha j lambda', real=True)
rl = sp.Function('rho_l')(p)
rg = sp.Function('rho_g')(p)
g = sp.Function('g')(p, a, j)
ul = (j - a * g) / (1 - a)
U = sp.Matrix([(1 - a) * rl, a * rg, (1 - a) * rl * ul + a * rg * g])
F = sp.Matrix([(1 - a) * rl * ul, a * rg * g, (1 - a) * rl * ul**2 + a * rg * g**2 + p])
W = sp.Matrix([p, a, j])
M = U.jacobian(W)
B = F.jacobian(W)
# short names
RL, RG, G_, Gp, Ga, Gj, kl, kg = sp.symbols('rho_l rho_g g g_p g_a g_j kappa_l kappa_g', real=True)
sub = [(sp.Derivative(g, p), Gp), (sp.Derivative(g, a), Ga), (sp.Derivative(g, j), Gj),
       (sp.Derivative(rl, p), kl), (sp.Derivative(rg, p), kg), (g, G_), (rl, RL), (rg, RG)]
M = sp.simplify(M.subs(sub)); B = sp.simplify(B.subs(sub))
out = []
out.append('M = dU/dW:'); out.append(sp.pretty(M, use_unicode=False, wrap_line=False))
out.append('B = dF/dW:'); out.append(sp.pretty(B, use_unicode=False, wrap_line=False))
detM = sp.factor(M.det())
out.append('det M = ' + str(detM))
E = sp.factor(M[:2, :2].det())
Hj = sp.factor(M[2, 2])
out.append('EOS block det d(U1,U2)/d(p,alpha) = ' + str(E))
out.append('dU3/dj = ' + str(Hj))
assert sp.simplify(detM - E * Hj) == 0
P = sp.Poly(sp.expand((B - lam * M).det()), lam)
c = [sp.factor(x) for x in P.all_coeffs()]      # lam^3 .. lam^0
out.append('P(lam) = det(B - lam M) = c3 lam^3 + c2 lam^2 + c1 lam + c0')
for k, x in zip((3, 2, 1, 0), c):
    out.append(f'c{k} = {x}')
assert sp.simplify(c[0] + detM) == 0
# value of P at lam = ug and lam = ul (sign structure)
ULs = (j - a * G_) / (1 - a)
Pug = sp.factor(sp.simplify(P.as_expr().subs(lam, G_)))
Pul = sp.factor(sp.simplify(P.as_expr().subs(lam, ULs)))
out.append('P(ug) = ' + str(Pug))
out.append('P(ul) = ' + str(Pul))
# Zuber-Findlay with constant coefficients: g_p = g_a = 0, g_j = C0
C0 = sp.symbols('C_0', positive=True)
Pz = sp.Poly(sp.expand(P.as_expr().subs({Gp: 0, Ga: 0, Gj: C0})), lam)
cz = [sp.factor(x) for x in Pz.all_coeffs()]
out.append('--- constant-coefficient drift flux (g_p = g_alpha = 0, g_j = C0) ---')
for k, x in zip((3, 2, 1, 0), cz):
    out.append(f'c{k} = {x}')
# change of variable lam = ul + mu and leading behaviour as eps = dU3/dj -> 0
eps = sp.symbols('epsilon', real=True)
out.append('--- singular limit: substitute g_j from dU3/dj = eps ---')
gj_eps = sp.solve(sp.Eq(Hj, eps), Gj)[0]
Pe = sp.Poly(sp.expand(P.as_expr().subs(Gj, gj_eps)), lam)
ce = [sp.factor(x) for x in Pe.all_coeffs()]
for k, x in zip((3, 2, 1, 0), ce):
    out.append(f'c{k}(eps) = {x}')
    out.append(f'   c{k}(eps=0) = {sp.factor(x.subs(eps, 0))}')
txt = '\n'.join(out)
print(txt)
import pickle, sys
if len(sys.argv) > 1:
    open(sys.argv[1], 'w').write(txt + '\n')
