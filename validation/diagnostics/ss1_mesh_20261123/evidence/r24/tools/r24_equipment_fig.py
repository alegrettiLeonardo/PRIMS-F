"""Round 24: equipment states of one cycle window, autonomous SS1 against the digitized experiment (phase-aligned on a
P_b minimum, both signals untouched otherwise): P_b, P_s, inlet gas mass flow, separator gas volume and riser liquid.
One y-axis per panel. usage: r24_equipment_fig.py RUN_DIR FIG10_DIR OUT.png t_end_window"""
import os, sys
import numpy as np
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt

run, fig10, out, t1 = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4])


def csv(p):
    with open(p) as f:
        h = f.readline().strip().split(',')
    m = np.atleast_2d(np.genfromtxt(p, delimiter=',', skip_header=1, invalid_raise=False))
    return {k: m[:, i] for i, k in enumerate(h) if i < m.shape[1]}


def minima(t, v, sep=40.0):
    o = []
    for i in range(1, len(t) - 1):
        if v[i] < v[i - 1] and v[i] <= v[i + 1]:
            w = (t > t[i] - sep) & (t < t[i] + sep)
            if v[i] == v[w].min():
                o.append(i)
    return o


m = csv(os.path.join(run, 'monitor.csv')); e = csv(os.path.join(run, 'equipment.csv'))
ex = {k: np.loadtxt(os.path.join(fig10, 'bbn2010_fig10_%s.csv' % k), delimiter=',', skiprows=1) for k in ('P_b_bar', 'P_s_bar', 'Q_g0_L_s')}
t = m['time_s']; w = (t >= t1 - 300) & (t <= t1)
pb = m['p_riser_base_Pa'] / 1e5
im = minima(t[w], pb[w]); tsim0 = t[w][im[0]] if im else t1 - 300
ie = minima(ex['P_b_bar'][:, 0], ex['P_b_bar'][:, 1]); texp0 = ex['P_b_bar'][ie[0], 0]
sh = tsim0 - texp0
fig, ax = plt.subplots(5, 1, figsize=(10, 11), sharex=True)
K = '#2a6fdb'; X = '#3d3d3a'
ax[0].plot(t[w], pb[w], color=K, lw=1.2, label='PRIMS-F, autonomous equipment'); ax[0].plot(ex['P_b_bar'][:, 0] + sh, ex['P_b_bar'][:, 1], color=X, lw=1.0, label='experiment (BBN 2010 Fig. 10, digitized, shifted %.1f s)' % sh)
ax[0].set_ylabel('P_b (bar abs)'); ax[0].legend(fontsize=7, loc='lower left')
we = (e['time_s'] >= t1 - 300) & (e['time_s'] <= t1)
ax[1].plot(e['time_s'][we], e['p_sep_Pa'][we] / 1e5, color=K, lw=1.2); ax[1].plot(ex['P_s_bar'][:, 0] + sh, ex['P_s_bar'][:, 1], color=X, lw=1.0)
ax[1].set_ylabel('P_s (bar abs)')
rs = 1.2040309482308293e-3   # kg per standard litre
q = e['mg_feed_to_pipe_kg_s'][we] if e['mg_feed_to_pipe_kg_s'][we].max() > 0 else np.interp(e['time_s'][we], t, m['mdot_g_in_kg_s'])
ax[2].plot(e['time_s'][we], q / rs, color=K, lw=1.2); ax[2].plot(ex['Q_g0_L_s'][:, 0] + sh, ex['Q_g0_L_s'][:, 1], color=X, lw=1.0)
ax[2].set_ylabel('inlet gas (std L/s)')
ax[3].plot(e['time_s'][we], e['Vg_sep_m3'][we] * 1e3, color=K, lw=1.2); ax[3].set_ylabel('separator gas volume (L)')
ax[4].plot(t[w], m['Ml_riser_kg'][w], color=K, lw=1.2); ax[4].set_ylabel('riser liquid (kg)'); ax[4].set_xlabel('simulation time (s)')
for a in ax:
    a.grid(alpha=0.3); a.spines[['top', 'right']].set_visible(False)
fig.suptitle('SS1, Euler N51, Burr isothermal EOS, lumped separator + gas feed (synthetic parameters): %s' % os.path.basename(run), fontsize=9)
fig.tight_layout(); fig.savefig(out, dpi=130); print(out)
