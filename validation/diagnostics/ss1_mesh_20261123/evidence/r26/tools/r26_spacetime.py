#!/usr/bin/env python3
"""R26 space-time diagrams of p, alpha, u_g and u_l along the physical arc length s of the single pipeline-riser
domain (1-D model fields, cell values as computed: piecewise constant per cell and per snapshot, no interpolation, not
a 3-D CFD field). One row per run, four panels (one variable each): p and alpha sequential (one hue), velocities
diverging around zero (two hues, neutral midpoint). Window = last N cycles (P_b minima) unless given.
Also writes a trimmed copy of the run (fields / monitor / junction_transmission / front restricted to the window,
metadata and status copied) for the PyVista animation tool.
usage: r26_spacetime.py OUT_PNG TRIM_ROOT N_CYC LABEL=RUN_DIR ..."""
import gzip, os, shutil, sys
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.colors import TwoSlopeNorm

INK = '#0b0b0b'


def opn(d, name):
    p = os.path.join(d, name)
    return open(p) if os.path.exists(p) else gzip.open(p + '.gz', 'rt')


def window(d, ncyc):
    with opn(d, 'monitor.csv') as f:
        h = f.readline().strip().split(','); it, ip = h.index('time_s'), h.index('p_riser_base_Pa')
        m = np.array([[float(x.split(',')[it]), float(x.split(',')[ip])] for x in f if x.strip()])
    t, pb = m[:, 0], m[:, 1]
    w = t >= max(0.25 * t[-1], 150.0); tw, pw = t[w], pb[w]
    tt = np.arange(tw[0], tw[-1], 0.25); vv = np.interp(tt, tw, pw) - pw.mean()
    F = np.abs(np.fft.rfft(vv * np.hanning(len(vv)))); fr = np.fft.rfftfreq(len(vv), 0.25); F[0] = 0; T = 1 / fr[np.argmax(F)]
    mins = []
    for i in range(1, len(pw) - 1):
        if pw[i] <= pw[i - 1] and pw[i] < pw[i + 1]:
            s = (tw > tw[i] - 0.4 * T) & (tw < tw[i] + 0.4 * T)
            if pw[i] <= pw[s].min() and pw[s].max() - pw[i] > 0.3 * np.ptp(pw) and (not mins or tw[i] - mins[-1] > 0.4 * T):
                mins.append(tw[i])
    mins = mins[-(ncyc + 1):]
    return mins[0], mins[-1]


def trim(d, out, a, b):
    os.makedirs(out, exist_ok=True)
    for n in ('run_metadata.txt', 'run_status.txt'):
        shutil.copy(os.path.join(d, n), out)
    for n, tcol in (('fields.csv', 'time_s'), ('monitor.csv', 'time_s'), ('junction_transmission.csv', 'time_s'), ('front.csv', 'time_s')):
        try:
            with opn(d, n) as f, open(os.path.join(out, n), 'w') as g:
                h = f.readline(); g.write(h); k = h.strip().split(',').index(tcol)
                for l in f:
                    try: t = float(l.split(',')[k])
                    except (ValueError, IndexError): continue
                    if a <= t <= b: g.write(l)
        except FileNotFoundError:
            pass


def fields(d, a, b):
    with opn(d, 'fields.csv') as f:
        h = f.readline().strip().split(','); c = {k: i for i, k in enumerate(h)}
        rows = []
        for l in f:
            x = l.split(',')
            t = float(x[0])
            if a <= t <= b: rows.append([float(x[c[k]]) for k in ('time_s', 's_m', 'theta_rad', 'p_Pa', 'alpha', 'ug_m_s', 'ul_m_s')])
    F = np.array(rows); ts = np.unique(F[:, 0])
    n = int((F[:, 0] == ts[0]).sum()); F = F[:len(ts) * n].reshape(len(ts), n, -1)
    return ts, F


def edges(c):
    e = np.empty(len(c) + 1); e[1:-1] = 0.5 * (c[1:] + c[:-1]); e[0] = c[0] - (e[1] - c[0]); e[-1] = c[-1] + (c[-1] - e[-2]); return e


def main():
    png, troot, ncyc = sys.argv[1], sys.argv[2], int(sys.argv[3])
    runs = [x.split('=', 1) for x in sys.argv[4:]]
    fig, axs = plt.subplots(len(runs), 4, figsize=(15, 3.6 * len(runs)), squeeze=False)
    for i, (lab, d) in enumerate(runs):
        a, b = window(d, ncyc)
        trim(d, os.path.join(troot, os.path.basename(d) + '_trim'), a, b)
        ts, F = fields(d, a, b)
        s = F[0, :, 1]; th = F[0, :, 2]; sj = 0.5 * (s[np.argmax(th > 0) - 1] + s[np.argmax(th > 0)])
        lo = sj - 15.0; k = s >= lo                      # last 15 m of pipeline + riser
        se = edges(s[k]); te = edges(ts)
        ug = np.ma.masked_where(F[:, k, 4] < 1e-4, F[:, k, 5])     # gas absent: closure value, not a transport speed
        spec = (('p (bar a)', F[:, k, 3] / 1e5, 'Oranges', None), ('α (–)', F[:, k, 4], 'Blues', (0, 1)),
                ('u_g (m/s) — cinza: gás ausente (α < 10⁻⁴)', ug, 'RdBu_r', 'div'), ('u_l (m/s)', F[:, k, 6], 'RdBu_r', 'div'))
        for j, (nm, M, cm, lim) in enumerate(spec):
            ax = axs[i, j]
            if lim == 'div':
                vmax = np.percentile(np.abs(np.ma.compressed(M) if np.ma.isMaskedArray(M) else M), 99.5)
                norm = TwoSlopeNorm(vmin=-vmax, vcenter=0.0, vmax=vmax)
                cmap = plt.get_cmap(cm).copy(); cmap.set_bad('#cfcdc8')
                pc = ax.pcolormesh(se, te - a, M, cmap=cmap, norm=norm, shading='flat', rasterized=True)
            else:
                pc = ax.pcolormesh(se, te - a, M, cmap=cm, shading='flat', rasterized=True,
                                   vmin=lim[0] if lim else None, vmax=lim[1] if lim else None)
            cb = fig.colorbar(pc, ax=ax, fraction=0.05, pad=0.02); cb.set_label(nm.split(' — ')[0], fontsize=8); cb.ax.tick_params(labelsize=7)
            ax.axvline(sj, color=INK, lw=0.8, ls='--')
            ax.set_xlabel('s (m) — junção tracejada', fontsize=8); ax.tick_params(labelsize=7)
            if j == 0: ax.set_ylabel(f'{lab}\nt − t₀ (s)', fontsize=8)
            ax.set_title(nm, fontsize=9, color=INK)
        print(f'{lab}: window {a:.2f}-{b:.2f} s, {len(ts)} snapshots, {int(k.sum())} cells shown (s >= {lo:.1f} m), junction s = {sj:.2f} m')
    fig.suptitle('Diagramas espaço–tempo (campos 1-D do modelo, valor por célula e por instantâneo, sem interpolação)', fontsize=10, color=INK)
    fig.tight_layout(); fig.savefig(png, dpi=130)


if __name__ == '__main__':
    main()
