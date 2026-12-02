#!/usr/bin/env python3
"""R27.6: riser-base pressure and void fraction of critical windows, default closure vs interfacial-velocity variant
(real monitor.csv data only). usage: r276_window_plot.py OUT_PNG TITLE LABEL=RUN_DIR [LABEL=RUN_DIR ...]"""
import csv
import os
import sys
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt  # noqa: E402

out, title, runs = sys.argv[1], sys.argv[2], [a.split('=', 1) for a in sys.argv[3:]]
C = ['#0072B2', '#D55E00', '#009E73', '#CC79A7']
fig, axs = plt.subplots(2, 1, figsize=(9, 6), sharex=True)
for (lab, d), c in zip(runs, C):
    t, p, a = [], [], []
    with open(os.path.join(d, 'monitor.csv')) as f:
        r = csv.reader(f)
        h = [x.strip() for x in next(r)]
        it, ip, ia = h.index('time_s'), h.index('p_riser_base_Pa'), h.index('alpha_riser_base')
        for row in r:
            try:
                v = (float(row[it]), float(row[ip]) / 1e5, float(row[ia]))
            except (ValueError, IndexError):
                continue
            t.append(v[0]), p.append(v[1]), a.append(v[2])
    axs[0].plot(t, p, color=c, lw=1.4, label=lab)
    axs[1].plot(t, a, color=c, lw=1.4, label=lab)
    axs[0].plot(t[-1:], p[-1:], 'o', color=c, ms=5)
axs[0].set_ylabel('p na base do riser (bar)')
axs[1].set_ylabel('α na base do riser')
axs[1].set_xlabel('t (s)')
axs[0].set_title(title, fontsize=10)
for ax in axs:
    ax.grid(True, color='#d0d0d0', lw=0.5)
    for s in ('top', 'right'):
        ax.spines[s].set_visible(False)
axs[0].legend(fontsize=8, frameon=False)
fig.tight_layout()
fig.savefig(out, dpi=130)
print('written', out)
