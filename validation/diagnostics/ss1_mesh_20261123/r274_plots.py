#!/usr/bin/env python3
"""Round 27.4 report figures. usage: r274_plots.py RESULTS_ROOT AUDIT_DIR (figures in AUDIT_DIR/plots)."""
import csv
import os
import sys
from decimal import Decimal

import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

RES, AUD = sys.argv[1], sys.argv[2]
OUT = os.path.join(AUD, 'plots'); os.makedirs(OUT, exist_ok=True)
C = ['#0072B2', '#D55E00', '#009E73']; LS = ['-', '--', ':']
plt.rcParams.update({'font.size': 9, 'axes.spines.top': False, 'axes.spines.right': False, 'axes.grid': True,
                     'grid.color': '#e6e6e6', 'grid.linewidth': 0.6, 'lines.linewidth': 1.4, 'figure.dpi': 130,
                     'legend.frameon': False})


def num(x):
    x = x.strip()
    try:
        return float(x)
    except ValueError:
        k = max(x.rfind('-'), x.rfind('+'))
        return float(x[:k] + 'E' + x[k:]) if k > 0 else np.nan


def table(p):
    r = list(csv.DictReader(open(p)))
    return {k.strip(): np.array([num(x[k]) for x in r]) for k in r[0].keys()}


done = []
# 1. FACTORED / DIRECT against the real128 reference
d = os.path.join(AUD, 'evidence', 'factored_quad')
rows = {}
for fn, lab in (('rec_dbl.txt', 'dbl'), ('rec_quad.txt', 'quad')):
    for l in open(os.path.join(d, fn)):
        t = l.split(); rows.setdefault(tuple(t[:5]), {})[lab] = t
es, ef, ed = {}, {}, {}
for k, v in rows.items():
    e = float(k[4]); a, q = v['dbl'], v['quad']
    if int(a[5]) or int(q[5]):
        continue
    V = max(abs(Decimal(q[6])), abs(Decimal(q[7])))
    ef[e] = max(ef.get(e, 0.0), float(abs(Decimal(a[6]) - Decimal(q[6])) / V))
    if not int(a[12]):
        ed[e] = max(ed.get(e, 0.0), float(abs(Decimal(a[13]) - Decimal(q[6])) / V))
fig, ax = plt.subplots(figsize=(6.2, 3.4))
xs = sorted(x for x in ef if x > 0)
ax.loglog(xs, [max(ef[x], 1e-18) for x in xs], color=C[0], marker='o', ms=4, label='FACTORED')
ax.loglog(xs, [max(ed[x], 1e-18) for x in xs], color=C[1], ls='--', marker='s', ms=4, label='DIRECT (R27.2 path)')
ax.set_xlabel('liquid holdup e = 1 - alpha'); ax.set_ylabel('max |u_l(double) - u_l(real128)| / V')
ax.set_title('Recovery vs real128 reference (480 states; e = 0 off the log axis)', loc='left', fontsize=9)
ax.legend(loc='upper right'); plt.tight_layout(); plt.savefig(os.path.join(OUT, 'factored_vs_quad.png')); plt.close(); done.append('factored_vs_quad.png')
# 2. T3C05 window: R27.3 stops, R27.4 completes
fig, ax = plt.subplots(figsize=(7.0, 3.2))
for k, (run, lab) in enumerate(((os.path.join(RES, 'r273', 'runs', 'X_T3C05_GFR'), 'R27.3 (H4R): stop 9621'),
                                (os.path.join(RES, 'r274', 'runs', 'X_T3C05_GFH'), 'R27.4 (H4R + H7R): completed'))):
    a = table(os.path.join(run, 'monitor.csv'))
    ax.plot(a['time_s'], a['p_riser_base_Pa'] / 1e5, color=C[k], ls=LS[k], label=lab)
ax.set_xlabel('time (s)'); ax.set_ylabel('pressure at the riser base (bar a)')
ax.set_title('Critical window T3C05, gas-exposed top', loc='left', fontsize=9); ax.legend(loc='lower right')
plt.tight_layout(); plt.savefig(os.path.join(OUT, 'T3C05_window_pressure.png')); plt.close(); done.append('T3C05_window_pressure.png')
# 3. junction share of CPU per window
W = ['T4C06', 'T4C01', 'T4C05', 'T3C05', 'T3C08', 'T3C04', 'T4C09', 'T3C03', 'T3C11', 'T3C12', 'T3C06']
sh = []
for w in W:
    s = {}
    for l in open(os.path.join(RES, 'r274', 'runs', 'X_%s_GFH' % w, 'run_status.txt'), errors='replace'):
        if '=' in l:
            kk, vv = l.split('=', 1); s[kk.strip()] = vv.strip()
    sh.append(100 * float(s['junction_face_cpu_s'].split()[0]) / float(s['cpu_seconds'].split()[0]))
fig, ax = plt.subplots(figsize=(6.8, 3.0))
ax.bar(range(len(W)), sh, color=C[0], width=0.6)
ax.set_xticks(range(len(W))); ax.set_xticklabels(W, rotation=0, fontsize=8); ax.set_ylim(0, 100)
ax.set_ylabel('junction face solutions, % of CPU'); ax.grid(axis='x', visible=False)
for i, v in enumerate(sh):
    ax.text(i, v + 1.5, '%.0f' % v, ha='center', fontsize=7)
ax.set_title('Cost of the junction in the critical windows (R27.4, measured)', loc='left', fontsize=9)
plt.tight_layout(); plt.savefig(os.path.join(OUT, 'junction_cpu_share.png')); plt.close(); done.append('junction_cpu_share.png')
print('written:', ' '.join(done))
