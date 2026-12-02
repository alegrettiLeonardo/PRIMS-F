#!/usr/bin/env python3
"""R27.1 P4: gas stagnation limit j* (u_g = 0, i.e. lambda_2 = 0 at alpha -> 0) per closure variant.
(a) riser base of the case (theta = 2.334 deg, D = 52.54 mm); (b) Bendiksen (1984) Table 1 point D = 5.00 cm, theta = -5 deg
(liquid flowing down a 5 deg pipe), where the fitted coefficients C0 = 0.98 +- 0.02, v0 = -0.41 +- 0.03 m/s give
v_L0 = 0.41/0.98 = 0.4184 m/s (a ratio of fit coefficients, not a directly measured stagnation velocity).
usage: jstar.py OUT_CSV"""
import sys, os, math, csv
from scipy.optimize import brentq
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import r271_closure as rc
from r271_closure import Variant
rows = []
for label, D, thd in (('riser base of the case', 0.05254, 2.334), ('Bendiksen 1984 Table 1, D = 5.00 cm, -5 deg', 0.0500, 5.0)):
    th = math.radians(thd); vref = math.sqrt(rc.G * D)
    for form, dn in (('BBN', 'ABS'), ('BBN_SIN2', 'ABS'), ('B1984', 'ABS'), ('B1984', 'B1984')):
        v = Variant(form, 'SMOOTH', downflow=dn, d=D)
        f = lambda j: v.ug(j, th)
        js = brentq(f, -2.0 * vref, -1e-9, xtol=1e-14)
        cd, ud, dg, kink = v.g(js, th)
        r = dict(location=label, D_m=D, theta_deg=thd, variant=form + ('/DOWN' if dn == 'B1984' else '/ABS'), C0_at_jstar=cd, Ud_m_s=ud,
                 jstar_m_s=js, Fr_jstar=abs(js) / vref)
        if D == 0.05: r['vs_0p4184_percent'] = 100 * (abs(js) / (0.41 / 0.98) - 1); r['inside_1sigma_0p380_0p458'] = int(0.380 <= abs(js) <= 0.458)
        rows.append(r); print(r)
keys = []
for r in rows:
    for k in r:
        if k not in keys: keys.append(k)
with open(sys.argv[1], 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=keys); w.writeheader(); w.writerows(rows)
