"""R25 feed-compliance figure: cycle aligned on a P_b minimum; P_b, inlet gas flow normalized by its mean (model:
mass flow into the pipeline; experiment: BBN 2010 Fig. 10 Q_g0), and the feed-volume / inlet pressures of the
VOLUME_VALVE cases. Separate panels (no dual axes), experiment in black, cases in fixed order.
usage: r25_fig_feed.py OUT_PNG FIG10_DIR t0 t1 LABEL=RUN_DIR ...
"""
import sys
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

out, f10, t0, t1 = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
pairs = [a.split('=', 1) for a in sys.argv[5:]]
COL = ['#7f7f7f', '#1f77b4', '#ff7f0e', '#2ca02c', '#9467bd']
rd = lambda p: np.genfromtxt(p, delimiter=',', names=True)
fig, ax = plt.subplots(3, 1, figsize=(8.5, 8.2), sharex=True)
pb = rd(f10 + '/bbn2010_fig10_P_b_bar.csv'); qg = rd(f10 + '/bbn2010_fig10_Q_g0_L_s.csv')
tm = pb['t_s'][np.argmin(pb['value'])]
ax[0].plot(pb['t_s'] - tm, pb['value'], color='k', lw=1.6, label='experimento (BBN 2010 Fig. 10)')
ax[1].plot(qg['t_s'] - tm, qg['value'] / qg['value'].mean(), color='k', lw=1.6, label='Q_g experimento / média')
for k, (lab, d) in enumerate(pairs):
    m = rd(d + '/monitor.csv'); t = m['time_s']; c = COL[k % len(COL)]
    w0 = (t > t0 + 60) & (t < t1 - 60); ta = t[w0][np.argmin(m['p_riser_base_Pa'][w0])]
    x = t - ta; w = (x > -90) & (x < 90)
    ax[0].plot(x[w], m['p_riser_base_Pa'][w] / 1e5, color=c, lw=1.2, label=lab)
    g = m['mdot_g_in_kg_s']; gm = g[(t >= t0) & (t <= t1)].mean()
    ax[1].plot(x[w], g[w] / gm, color=c, lw=1.2, label=lab + ' ṁ_g entrada / média')
    try:
        e = rd(d + '/equipment.csv'); xe = e['time_s'] - ta; we = (xe > -90) & (xe < 90)
        if np.any(e['p_feed_Pa'][we] > 0) and np.ptp(e['p_feed_Pa'][we]) > 0:
            ax[2].plot(xe[we], e['p_feed_Pa'][we] / 1e5, color=c, lw=1.2, label=lab + ' p do volume de alimentação')
            ax[2].plot(xe[we], e['p_inlet_Pa'][we] / 1e5, color=c, lw=1.0, ls='--', label=lab + ' p na entrada do oleoduto')
    except (OSError, ValueError):
        pass
ax[0].set_ylabel('P_b (bar abs)'); ax[1].set_ylabel('vazão de gás / média (–)'); ax[2].set_ylabel('pressão (bar abs)')
ax[2].set_xlabel('t − t(mín. de P_b) (s)')
for a in ax:
    a.grid(alpha=0.25, lw=0.5); a.legend(fontsize=7, loc='best', frameon=False)
ax[0].set_title('SS1: volume entre a V113 crítica e o oleoduto (parâmetros sintéticos) × experimento', fontsize=9)
fig.tight_layout(); fig.savefig(out, dpi=130)
print(out)
