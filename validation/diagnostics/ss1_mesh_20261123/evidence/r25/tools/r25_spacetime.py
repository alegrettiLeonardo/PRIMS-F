"""R25 space-time diagram: gas fraction alpha per cell (no interpolation) along the physical arc length s of the
continuous pipeline-riser domain against time, one panel per run, shared colour scale (sequential, one hue),
pipe/riser junction marked. P_b of the monitor in a separate panel underneath (no dual axis).
usage: r25_spacetime.py OUT_PNG t0 t1 LABEL=RUN_DIR ...
"""
import sys
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

out, t0, t1 = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
pairs = [a.split('=', 1) for a in sys.argv[4:]]
fig, ax = plt.subplots(len(pairs) + 1, 1, figsize=(9, 3.2 * len(pairs) + 2.4), sharex=True,
                       gridspec_kw={'height_ratios': [3] * len(pairs) + [1.4]})
ink = '#3b3b3b'
for k, (lab, d) in enumerate(pairs):
    m = np.genfromtxt(d + '/fields.csv', delimiter=',', skip_header=1)
    m = m[(m[:, 0] >= t0) & (m[:, 0] <= t1)]
    ts = np.unique(m[:, 0]); s = np.unique(m[:, 1])
    A = np.full((len(s), len(ts)), np.nan)
    it = {t: i for i, t in enumerate(ts)}; js = {v: j for j, v in enumerate(s)}
    for r in m:
        A[js[r[1]], it[r[0]]] = r[3]
    th = m[m[:, 0] == ts[0]][:, 2]
    sj = s[np.argmax(th > 0)] - 0.5 * (s[np.argmax(th > 0)] - s[np.argmax(th > 0) - 1])
    pc = ax[k].pcolormesh(ts, s, A, shading='nearest', cmap='Blues', vmin=0, vmax=1, rasterized=True)
    ax[k].axhline(sj, color=ink, lw=0.8, ls='--')
    ax[k].text(ts[0] + 2, sj + 0.6, 'base do riser (s = %.1f m)' % sj, color=ink, fontsize=7, va='bottom')
    ax[k].set_ylim(sj - 12.0, s.max() + 0.5 * (s[-1] - s[-2]))   # last 12 m of pipeline + riser (pipe upstream is uniform)
    ax[k].set_ylabel('s (m)'); ax[k].set_title('%s — fração de gás α por célula (campos a cada %.1f s)' % (lab, np.median(np.diff(ts))), fontsize=9)
    mo = np.genfromtxt(d + '/monitor.csv', delimiter=',', names=True)
    w = (mo['time_s'] >= t0) & (mo['time_s'] <= t1)
    ax[-1].plot(mo['time_s'][w], mo['p_riser_base_Pa'][w] / 1e5, lw=1.2, color=['#7f7f7f', '#1f77b4', '#ff7f0e'][k % 3], label=lab)
cb = fig.colorbar(pc, ax=ax[:-1], fraction=0.025, pad=0.01); cb.set_label('α (–)')
ax[-1].set_ylabel('P_b (bar abs)'); ax[-1].set_xlabel('t (s)'); ax[-1].legend(fontsize=7, frameon=False)
ax[-1].grid(alpha=0.25, lw=0.5)
fig.savefig(out, dpi=130, bbox_inches='tight')
print(out)
