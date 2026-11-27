"""R25 figure: one cycle of P_b, separator pressures, S104 level and valve openings, aligned at a P_b minimum, for the
incremental equipment cases against the digitized experiment (BBN 2010 Fig. 10, R23 digitization).
Separate panels per quantity (no dual axes); experiment in black; cases in fixed categorical order.
usage: r25_fig.py OUT_PNG FIG10_DIR t0 t1 LABEL=RUN_DIR ...
"""
import sys
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

out, f10, t0, t1 = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
pairs = [a.split('=', 1) for a in sys.argv[5:]]
COL = ['#7f7f7f', '#1f77b4', '#ff7f0e', '#2ca02c', '#9467bd', '#8c564b', '#e377c2', '#17becf']


def csv(p):
    with open(p) as f:
        h = f.readline().strip().split(',')
    m = np.atleast_2d(np.genfromtxt(p, delimiter=',', skip_header=1, invalid_raise=False))
    return {k: m[:, i] for i, k in enumerate(h) if i < m.shape[1]}


def last_min(t, v):
    w = (t > t0 + 60) & (t < t1 - 60)
    i = np.argmin(np.where(w, v, np.inf))
    return t[i]


fig, ax = plt.subplots(4, 1, figsize=(8.5, 10), sharex=True)
pb = csv(f10 + '/bbn2010_fig10_P_b_bar.csv'); ps = csv(f10 + '/bbn2010_fig10_P_s_bar.csv')
tm = pb['t_s'][np.argmin(pb['value'])]
ax[0].plot(pb['t_s'] - tm, pb['value'], color='k', lw=1.6, label='experimento (BBN 2010 Fig. 10)')
ax[1].plot(ps['t_s'] - tm, ps['value'], color='k', lw=1.6, label='P_s experimento')
for k, (lab, d) in enumerate(pairs):
    m = csv(d + '/monitor.csv'); t = m['time_s']; c = COL[k % len(COL)]
    ta = last_min(t, m['p_riser_base_Pa']); x = t - ta; w = (x > -70) & (x < 70)
    ax[0].plot(x[w], m['p_riser_base_Pa'][w] / 1e5, color=c, lw=1.2, label=lab)
    ax[1].plot(x[w], m['p_separator_Pa'][w] / 1e5, color=c, lw=1.2, label=lab + ' P_s (S104)')
    try:
        cr = csv(d + '/cranfield.csv'); xc = cr['time_s'] - ta; wc = (xc > -70) & (xc < 70)
        ax[1].plot(xc[wc], cr['p_S101_Pa'][wc] / 1e5, color=c, lw=1.0, ls='--', label=lab + ' p_S101')
        ax[2].plot(xc[wc], cr['z_S104_m'][wc], color=c, lw=1.2, label=lab)
        ax[3].plot(xc[wc], cr['yL'][wc], color=c, lw=1.2, label=lab + ' V126')
        ax[3].plot(xc[wc], cr['yP'][wc], color=c, lw=1.0, ls='--', label=lab + ' vent')
    except (OSError, KeyError):
        pass
ax[0].set_ylabel('P_b (bar abs)'); ax[1].set_ylabel('pressão (bar abs)'); ax[2].set_ylabel('nível S104 z (m)')
ax[3].set_ylabel('abertura (–)'); ax[3].set_xlabel('t − t(mín. de P_b) (s)')
for a in ax:
    a.grid(alpha=0.25, lw=0.5); a.legend(fontsize=7, loc='best', frameon=False)
ax[0].set_title('SS1: ciclo alinhado no mínimo de P_b — casos incrementais de equipamentos (parâmetros sintéticos)', fontsize=9)
fig.tight_layout(); fig.savefig(out, dpi=130)
print(out)
