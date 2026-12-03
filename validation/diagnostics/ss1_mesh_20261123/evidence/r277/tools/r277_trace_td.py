#!/usr/bin/env python3
"""R27.7: Taitel-Dukler margin (rho_g S_i form) of the ACCEPTED pipe-side junction traces (junction_transmission.csv).
Independent re-implementation of module_flow_regime.stratified_stability_margin (form 1). Reads outputs only.
usage: r277_trace_td.py RUN_DIR [t0] [theta_deg] [D]"""
import csv, math, sys
run = sys.argv[1]; t0 = float(sys.argv[2]) if len(sys.argv) > 2 else 0.0
theta = math.radians(float(sys.argv[3]) if len(sys.argv) > 3 else -2.0); D = float(sys.argv[4]) if len(sys.argv) > 4 else 0.05254
rhol0, pl0, cl, Rg, Tg, g = 997.05, 101325.0, 1498.0, 287.0, 292.95, 9.81
def gamma_of_alpha(a):
    # gas area fraction a = (pi*gam - sin(pi*gam)cos(pi*gam))/pi with gam = gas wetted fraction? use liquid angle form:
    # liquid fraction 1-a = (d - sin d)/(2 pi), d = 2 pi (1-gam): solve for gam in (0,1) by bisection on gas fraction
    lo, hi = 0.0, 1.0
    for _ in range(200):
        m = 0.5*(lo+hi); d = 2*math.pi*(1-m); al = (d-math.sin(d))/(2*math.pi)
        if 1-al < a: lo = m
        else: hi = m
    return 0.5*(lo+hi)
def margin(a, ug, rl, rg):
    gam = gamma_of_alpha(a); head = math.sin(0.5*math.pi*(1-gam))**2
    den = rg*D*math.sin(math.pi*gam); crit2 = head**2*(rl-rg)*g*math.cos(theta)*math.pi/4*D*D*a/den
    return ug*ug-crit2, crit2
rows = list(csv.DictReader(open(run + '/junction_transmission.csv')))
n = 0; nun = 0; first = None; worst = None
for r in rows:
    try:
        t = float(r['time_s']); a = float(r['alpha_pipe_star']); p = float(r['p_L_star_Pa']); gl = float(r['Gl_star_kg_m2_s']); gg = float(r['Gg_star_kg_m2_s'])
    except (ValueError, KeyError):
        continue
    if t < t0 or not (0 < a < 1) or not math.isfinite(p): continue
    rl = rhol0 + (p-pl0)/cl**2; rg = p/(Rg*Tg); ug = gg/(a*rg)
    m, c2 = margin(a, ug, rl, rg); n += 1
    if m >= 0:
        nun += 1; first = first or (t, a, ug, m)
    if worst is None or m > worst[3]: worst = (t, a, ug, m, r['configuration'])
print(f'run={run} accepted traces={n} TD-unstable={nun} first_unstable={first} max_margin={worst}')
