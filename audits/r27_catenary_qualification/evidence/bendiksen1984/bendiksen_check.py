#!/usr/bin/env python3
"""R27 P2.1 - checks against the original Bendiksen (1984), Int. J. Multiphase Flow 10(4) 467-483.
(1) jump of the bubble velocity v_B at Fr = 3.5 for the BBN 2010 printed form (C0 = 1.05 + 0.15 sin t) and for the
    original angular interpolation (C0(0) + [C0(90) - C0(0)] sin^2 t, Fig. 11 caption, p. 475) with the same end values;
(2) Froude range of the D = 5.00 cm data (Table 1, p. 472);
(3) BBN printed form vs Table 1 at D = 5.00 cm (theta = 0 and -5 deg, no diameter scaling);
(4) bubble stagnation velocity in liquid down-flow, v_L0 = -v0/C0 (Table 1), vs the PRIMS-F junction admissibility
    limit j* = Vgj/C0 (lambda2 = C0 j + Vgj = 0) of the BBN form extended to j < 0 with |j|.
Table 1 rows are (D cm, theta deg, C0, v0 m/s, dC0, dv0, vL range m/s), read from the PDF (text layer + page image)."""
import math
g = 9.81


def bbn(theta_deg, d):
    t = math.radians(theta_deg)
    vref = math.sqrt(g * d)
    return 1.05 + 0.15 * math.sin(t), vref * (0.35 * math.sin(t) + 0.54 * math.cos(t))


D = 0.05254
vref = math.sqrt(g * D)
print(f'(1) v_B jump at Fr = 3.5, riser D = {D*1000:.2f} mm, sqrt(gD) = {vref:.4f} m/s')
print('  theta | BBN sin: jump/sqrt(gD)  % of v_B | original sin^2: jump/sqrt(gD)  % of v_B')
for td in (2.33, 10, 30, 45, 60, 75, 90):
    t = math.radians(td); s, c = math.sin(t), math.cos(t)
    jb = 0.525 * (1 - s) - 0.54 * c          # (1.2 - C0_low) * 3.5 + Ud_high - Ud_low, BBN
    jo = c * (0.525 * c - 0.54)              # same with C0_low = 1.05 + 0.15 sin^2
    vb = 1.2 * 3.5 + 0.35 * s
    print(f'  {td:5.2f} | {jb:+.4f}  {100*jb/vb:+.2f} % | {jo:+.4f}  {100*jo/vb:+.2f} %')
print('  measurement uncertainty quoted by Bendiksen (p. 471): 2-4 % on v_B')
print('  Fr where the two branches give the same v_B (continuity point): BBN 3.6 cos/(1 - sin); sin^2 form 3.6/cos')
for td in (0, 2.33, 10, 30):
    t = math.radians(td); s, c = math.sin(t), math.cos(t)
    print(f'   theta {td:5.2f}: BBN {0.54*c/(0.15*(1-s)):.3f}  sin^2 {3.6/c:.3f}')
print('  switch at Fr = 2.3 (Bendiksen p. 476 recommendation for theta in [0, 30]), theta = 0:')
jb = 0.15 * 2.3 - 0.54
print(f'   BBN coefficients (v0h = 0.54 sqrt(gD)): jump {jb:+.4f} sqrt(gD) = {100*jb/(1.2*2.3):+.2f} % of v_B')
d24 = 0.0242; v24 = math.sqrt(g * d24)
c0l, v0l, c0h, v0h = 1.009, 0.181, 1.188, 0.000   # Table 1, D = 2.42 cm, theta = 0, lowest and highest intervals
jm = (c0h - c0l) * 2.3 - (v0l - v0h) / v24
print(f'   measured D = 2.42 cm coefficients (C0 {c0l}/{c0h}, v0 {v0l}/{v0h} m/s): jump {jm:+.4f} sqrt(gD)'
      f' = {100*jm/(c0h*2.3+v0h/v24):+.2f} % of v_B')

d5 = 0.05
v5 = math.sqrt(g * d5)
print(f'\n(2) D = 5.00 cm data: vL <= 1.15 m/s -> Fr <= {1.15/v5:.2f}; transition (Fig. 12) measured only for D = 1.92, 2.42 cm')

print('\n(3) BBN printed form at D = 5.00 cm vs Table 1 (no scaling)')
for th, c0m, v0m, dc, dv in ((0, 1.00, 0.33, 0.04, 0.02),):
    c0b, udb = bbn(th, d5)
    print(f'  theta {th:+d}: C0 BBN {c0b:.4f} vs {c0m:.2f}+-{dc:.2f} ({(c0b-c0m)/dc:+.1f} sigma);'
          f' Ud BBN {udb:.4f} m/s vs v0 {v0m:.2f}+-{dv:.2f} ({100*(udb-v0m)/v0m:+.1f} %, {(udb-v0m)/dv:+.1f} sigma)')

print('\n(4) liquid down-flow (Bendiksen theta < 0 = liquid flowing down): stagnation v_L0 = -v0/C0')
rows = [(1.92, -5, 0.984, -0.114, None, None), (2.42, -2, 0.985, -0.190, None, None),
        (2.42, -5, 0.976, -0.193, None, None), (2.42, -15, 0.983, -0.246, None, None),
        (2.42, -30, 0.944, -0.256, None, None), (5.00, -5, 0.98, -0.41, 0.02, 0.03)]
for d, th, c0, v0, dc, dv in rows:
    vl0 = -v0 / c0
    extra = ''
    if dc is not None:
        lo, hi = (-v0 - dv) / (c0 + dc), (-v0 + dv) / (c0 - dc)
        c0b, udb = bbn(-th, d / 100)
        extra = (f' [1-sigma box {lo:.3f}-{hi:.3f}]; BBN extended: C0 {c0b:.4f}, v0_eq = -Vgj = {-udb:.4f} m/s,'
                 f' j* = {udb/c0b:.4f} m/s ({100*(udb/c0b-vl0)/vl0:+.1f} %)')
    print(f'  D {d:4.2f} cm theta {th:+4d}: C0 {c0:.3f} v0 {v0:+.3f} m/s -> v_L0 {vl0:.3f} m/s{extra}')
c0b, udb = bbn(2.334, D)
print(f'  PRIMS-F riser base (D 52.54 mm, theta 2.334): C0 {c0b:.4f} Vgj {udb:.4f} j* = -{udb/c0b:.5f} m/s')
