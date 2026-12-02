#!/usr/bin/env python3
"""R27.1 P1/P2 - constitutive evidence: bubble velocity of every Bendiksen-family variant against Table 1 of
Bendiksen (1984, p. 472).  Table 1 gives, per tube, angle and liquid-velocity interval, the least-squares fit
v_B = C0 v_L + v0 of the measured bubble velocities (N experiments).  The 'data' used here are those fits sampled on
their own intervals (the individual points are not tabulated); deviations below the 2-4 % measurement uncertainty
(p. 471) cannot be resolved.  usage: bk84_fit.py OUTDIR"""
import sys, os, math, csv
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from r271_closure import Variant, G

out = sys.argv[1]; os.makedirs(out, exist_ok=True)
# D cm, theta deg, C0, v0 m/s, dC0, dv0, vL min, vL max, N      (Bendiksen 1984, Table 1, read from the page image)
T1 = [(1.92, -5, .984, -.114, .092, .054, .30, .85, 6), (1.92, -5, 1.024, .149, .032, .048, 1.00, 1.75, 11),
      (1.92, -5, 1.115, .074, .006, .022, 1.75, 5.0, 11), (1.92, 0, 1.045, .171, .014, .014, .30, 1.50, 26),
      (1.92, 0, 1.170, .000, .008, .027, 1.60, 4.40, 15), (2.42, -30, .944, -.256, .011, .012, .30, 2.20, 15),
      (2.42, -15, .983, -.246, .008, .010, .30, 2.40, 26), (2.42, -15, 1.073, .086, .039, .111, 2.40, 3.20, 10),
      (2.42, -15, 1.141, .047, .036, .133, 3.40, 4.20, 5), (2.42, -15, 1.18, 0., None, None, 4.20, 5.0, 2),
      (2.42, -5, .976, -.193, .029, .024, .30, 1.25, 19), (2.42, -5, 1.084, .086, .053, .094, 1.40, 2.10, 12),
      (2.42, -5, 1.146, .000, .009, .026, 2.15, 4.40, 26), (2.42, -2, .985, -.190, .08, .030, .30, .70, 15),
      (2.42, -2, 1.084, .100, .028, .035, .88, 1.60, 16), (2.42, -2, 1.16, 0., .006, .017, 1.60, 4.15, 28),
      (2.42, 0, 1.009, .181, .016, .013, .30, 1.10, 27), (2.42, 0, 1.067, .145, .072, .113, 1.20, 1.70, 11),
      (2.42, 0, 1.171, -.004, .005, .013, 1.73, 3.60, 37), (2.42, 0, 1.188, .000, .005, .015, 3.70, 5.0, 17),
      (2.42, 2, 1.008, .191, .016, .011, .30, 1.10, 28), (2.42, 2, 1.068, .140, .068, .091, 1.10, 1.55, 8),
      (2.42, 2, 1.190, .000, .004, .012, 1.60, 4.30, 35), (2.42, 5, .999, .223, .016, .013, .30, 1.10, 18),
      (2.42, 5, 1.090, .160, .054, .070, 1.20, 1.80, 11), (2.42, 5, 1.194, .025, .004, .010, 1.85, 5.0, 36),
      (2.42, 15, 1.023, .214, .04, .03, .40, 1.10, 6), (2.42, 15, 1.105, .180, .060, .080, 1.15, 1.85, 11),
      (2.42, 15, 1.191, .044, .005, .01, 1.90, 5.0, 40), (2.42, 30, 1.046, .230, .029, .020, .40, 1.00, 15),
      (2.42, 30, 1.123, .180, .055, .075, 1.10, 1.60, 7), (2.42, 30, 1.190, .086, .003, .008, 1.70, 4.30, 33),
      (2.42, 45, 1.097, .234, .012, .011, .30, 1.60, 23), (2.42, 45, 1.195, .120, .017, .035, 1.70, 3.60, 12),
      (2.42, 60, 1.120, .212, .012, .012, .40, 1.60, 25), (2.42, 60, 1.199, .135, .007, .023, 1.80, 5.0, 12),
      (2.42, 75, 1.135, .200, .012, .012, .30, 1.60, 20), (2.42, 75, 1.190, .155, .006, .017, 1.60, 5.0, 15),
      (2.42, 90, 1.196, .154, .002, .005, .30, 5.0, 64), (5.00, -5, .98, -.41, .02, .03, .15, 1.15, 13),
      (5.00, 0, 1.00, .33, .04, .02, .15, 1.00, 17)]
with open(os.path.join(out, 'bendiksen1984_table1.csv'), 'w', newline='') as f:
    w = csv.writer(f); w.writerow(['D_cm', 'theta_deg', 'C0', 'v0_m_s', 'dC0', 'dv0', 'vL_min', 'vL_max', 'N'])
    w.writerows(T1)


def variants(dcm):
    d = dcm / 100.0
    vr = math.sqrt(G * d)
    # tube-specific coefficients of the B1984 form from the lowest/highest intervals of Table 1
    if dcm == 2.42:
        k = dict(c0h=1.009, c0v=1.196, v0h=.181 / vr, v0v=.154 / vr)
    elif dcm == 5.00:
        k = dict(c0h=1.00, c0v=1.20, v0h=.33 / vr, v0v=0.35)
    else:
        k = dict(c0h=1.045, c0v=1.20, v0h=.171 / vr, v0v=0.35)
    vs = [Variant('BBN', 'STEP', d=d), Variant('BBN', 'LINEAR', d=d), Variant('BBN', 'SMOOTH', d=d),
          Variant('BBN_SIN2', 'STEP', d=d), Variant('BBN_SIN2', 'SMOOTH', d=d)]
    for b in ('STEP', 'WLINEAR', 'SMOOTH', 'VBHERM'):
        vs.append(Variant('B1984', b, d=d, **k))
    vs.append(Variant('B1984', 'SMOOTH', d=d, interval=(3.2, 4.0), name='B1984/SMOOTH[3.2,4.0]', **k))
    vs.append(Variant('B1984', 'SMOOTH', d=d, interval=(3.495, 3.505), name='B1984/SMOOTH[3.495,3.505]', **k))
    return vs, k


rows, det = [], []
for dcm in (2.42,):
    vs, k = variants(dcm)
    for var in vs:
        acc = {}
        for (d_, th, c0, v0, dc, dv, a, b, n) in T1:
            if d_ != dcm or th < 0:
                continue
            vl = np.linspace(a, b, 41)
            data = c0 * vl + v0
            mod = np.array([var.ug(x, math.radians(th)) for x in vl])
            rel = (mod - data) / data
            det.append(dict(D_cm=dcm, variant=var.name, theta=th, vL_min=a, vL_max=b, N=n,
                            rms_pct=100 * float(np.sqrt(np.mean(rel**2))), max_pct=100 * float(np.max(np.abs(rel))),
                            bias_pct=100 * float(np.mean(rel))))
            for key in ('all', 'le30' if th <= 30 else 'gt30', 'low' if b / var.vref <= 2.4 else ('high' if a / var.vref >= 3.2 else 'mid')):
                acc.setdefault(key, []).append((n, np.mean(rel**2), np.max(np.abs(rel))))
        r = dict(D_cm=dcm, variant=var.name)
        for key in ('all', 'le30', 'gt30', 'low', 'mid', 'high'):
            x = acc.get(key, [])
            if x:
                wsum = sum(t[0] for t in x)
                r[f'rms_{key}_pct'] = round(100 * math.sqrt(sum(t[0] * t[1] for t in x) / wsum), 3)
                r[f'max_{key}_pct'] = round(100 * max(t[2] for t in x), 3)
        rows.append(r)
        print(r)
with open(os.path.join(out, 'variant_vs_table1.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
with open(os.path.join(out, 'variant_vs_table1_by_interval.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(det[0].keys())); w.writeheader(); w.writerows(det)

# angular form of the low-branch C0 (lowest intervals, D = 2.42 cm): sin vs sin^2 between the measured end values
print('\nangular form of C0 (lowest interval, D = 2.42 cm): measured vs sin and sin^2 interpolation of the end values')
low = [(th, c0, dc) for (d_, th, c0, v0, dc, dv, a, b, n) in T1 if d_ == 2.42 and th >= 0 and a <= 0.4 and b <= 1.61 or (d_ == 2.42 and th == 90)]
ang = []
for th, c0, dc in low:
    s = math.sin(math.radians(th))
    c1 = 1.009 + (1.196 - 1.009) * s; c2 = 1.009 + (1.196 - 1.009) * s * s
    ang.append((th, c0, dc, c1, c2))
    print(f' theta {th:5.1f}: C0 {c0:.3f} +- {dc:.3f} | sin {c1:.3f} ({(c1-c0)/dc:+.1f} sigma) | sin^2 {c2:.3f} ({(c2-c0)/dc:+.1f} sigma)')
r1 = math.sqrt(np.mean([(x[3] - x[1])**2 for x in ang])); r2 = math.sqrt(np.mean([(x[4] - x[1])**2 for x in ang]))
print(f' rms deviation of C0: sin {r1:.4f}, sin^2 {r2:.4f}')
with open(os.path.join(out, 'angular_form_c0.csv'), 'w', newline='') as f:
    w = csv.writer(f); w.writerow(['theta_deg', 'C0_measured', 'dC0', 'C0_sin', 'C0_sin2']); w.writerows(ang)
    w.writerow(['rms', '', '', r1, r2])

# down-flow (flow frame: v_B' = C0 v_L + v0, v0 < 0 below the turning velocity)
print('\ndown-flow, lowest interval (bubble against the flow): model v_B = -u_g(j = -v_L)')
dn = []
for (d_, th, c0, v0, dc, dv, a, b, n) in T1:
    if th >= 0 or v0 >= 0:
        continue
    vs, k = variants(d_)
    vl = np.linspace(a, b, 41); data = c0 * vl + v0
    t = math.radians(-th)
    for nm, var in (('BBN/|j|', Variant('BBN', 'STEP', d=d_ / 100)), ('B1984/|j|', Variant('B1984', 'SMOOTH', d=d_ / 100, **k)),
                    ('B1984/DOWN', Variant('B1984', 'SMOOTH', d=d_ / 100, downflow='B1984', **k))):
        mod = np.array([-var.ug(-x, t) for x in vl])
        err = mod - data
        cd, ud, _, _ = var.g(-1e-9, t)
        dn.append(dict(D_cm=d_, theta=th, C0=c0, v0=v0, variant=nm, model_C0=round(cd, 4), model_v0=round(-ud, 4),
                       stagnation_data=round(-v0 / c0, 4), stagnation_model=round(ud / cd, 4),
                       rms_abs_m_s=round(float(np.sqrt(np.mean(err**2))), 4), max_abs_m_s=round(float(np.max(np.abs(err))), 4)))
        print(dn[-1])
with open(os.path.join(out, 'downflow_vs_table1.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(dn[0].keys())); w.writeheader(); w.writerows(dn)
# D = 5.00 cm, theta = 0
vs, k = variants(5.00)
print('\nD = 5.00 cm, theta = 0 (vL 0.15-1.00 m/s): data v_B = 1.00 vL + 0.33')
vl = np.linspace(.15, 1.0, 41); data = 1.00 * vl + .33
for var in (Variant('BBN', 'STEP', d=.05), Variant('B1984', 'SMOOTH', d=.05, **k)):
    mod = np.array([var.ug(x, 0.0) for x in vl]); rel = (mod - data) / data
    print(f' {var.name}: rms {100*np.sqrt(np.mean(rel**2)):.2f} %, max {100*np.max(np.abs(rel)):.2f} %')
