#!/usr/bin/env python3
"""Round 13: space-time maps of the phase velocities of one run and the approach to liquid
flow reversal in the riser. Reads ONLY solver outputs (fields.csv, junction_transmission.csv,
run_status.txt). The fields are those of the 1-D model (cell values, no interpolation in s).

Outputs in OUTDIR:
  spacetime_<label>_ul.png   u_l(s, t), diverging scale centred on zero, contour u_l = 0
  spacetime_<label>_ug.png   u_g(s, t), sequential scale
  reversal_<label>.png       riser profiles of j_l = (1 - alpha) u_l and of alpha at the last
                             snapshots before the end of the run (last valid state stated)
Usage: plot_velocity_maps.py OUTDIR LABEL=RUN_DIR [LABEL=RUN_DIR ...]
"""
import csv, os, sys

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import numpy as np

INK, MUTED = '#0b0b0b', '#6f6e6a'


def load(run):
    t, rows = [], {}
    for r in csv.DictReader(open(os.path.join(run, 'fields.csv'))):
        rows.setdefault(r['time_s'], []).append(r)
    keys = sorted(rows, key=float)
    n = len(rows[keys[0]])
    keys = [k for k in keys if len(rows[k]) == n]          # a killed run may truncate the last snapshot
    s = np.array([float(r['s_m']) for r in rows[keys[0]]])
    f = {k: np.array([[float(r[k]) for r in rows[tk]] for tk in keys]) for k in ('alpha', 'ul_m_s', 'ug_m_s', 'p_Pa')}
    return np.array([float(k) for k in keys]), s, f


def events(run):
    ev, prev = [], None
    p = os.path.join(run, 'junction_transmission.csv')
    if not os.path.exists(p):
        return ev
    for r in csv.DictReader(open(p)):
        try:
            c = int(round(float(r['configuration'])))
        except (KeyError, ValueError):
            continue
        if prev is not None and c != prev:
            ev.append((float(r['time_s']), 'SEAL' if c == 7 else 'PEN'))
        prev = c
    return ev


def status(run):
    p = os.path.join(run, 'run_status.txt')
    return dict(l.strip().split('=', 1) for l in open(p) if '=' in l) if os.path.exists(p) else {}


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for arg in sys.argv[2:]:
        lab, run = arg.split('=', 1)
        t, s, f = load(run)
        st = status(run)
        last = 'last valid state t = %.2f s (%s)' % (t[-1], st.get('termination_reason', 'running'))
        sj = s[np.argmax(np.diff(s) < 0) if np.any(np.diff(s) < 0) else 0]
        # the riser starts where the inclination turns positive: use the largest jump of alpha-independent s
        for name, key, cmap, lim in (('ul', 'ul_m_s', 'RdBu_r', None), ('ug', 'ug_m_s', 'Blues', None)):
            fig, ax = plt.subplots(figsize=(9.5, 4.6))
            v = f[key]
            if name == 'ul':
                m = float(np.nanmax(abs(v)))
                im = ax.pcolormesh(s, t, v, cmap=cmap, vmin=-m, vmax=m, shading='nearest')
                if np.nanmin(v) < 0 < np.nanmax(v):
                    ax.contour(s, t, v, levels=[0.0], colors=[INK], linewidths=0.9)
            else:
                im = ax.pcolormesh(s, t, v, cmap=cmap, shading='nearest')
            for te, what in events(run):
                ax.axhline(te, color=MUTED, lw=0.7, ls='--')
                ax.text(s[0], te, ' ' + what, color=INK, fontsize=7, va='bottom')
            cb = fig.colorbar(im, ax=ax); cb.set_label('u_%s (m/s)' % name[1])
            ax.set_xlabel('s along the line (m)'); ax.set_ylabel('t (s)')
            ax.set_title('%s: u_%s of the 1-D model, cell values; %s%s' % (
                lab, name[1], last, '; black line: u_l = 0' if name == 'ul' else ''), fontsize=9)
            fig.tight_layout(); fig.savefig(os.path.join(out, 'spacetime_%s_%s.png' % (lab, name)), dpi=130); plt.close(fig)
        # approach to the reversal: last snapshots, upper half of the line
        fig, ax = plt.subplots(1, 2, figsize=(11, 4.0))
        idx = list(range(max(0, len(t) - 6), len(t)))
        shades = plt.cm.Blues(np.linspace(0.35, 0.95, len(idx)))
        half = s >= 0.5 * (s[0] + s[-1])
        for c, i in zip(shades, idx):
            jl = (1 - f['alpha'][i]) * f['ul_m_s'][i]
            ax[0].plot(s[half], jl[half], color=c, lw=1.6, label='t = %.2f s' % t[i])
            ax[1].plot(s[half], f['alpha'][i][half], color=c, lw=1.6, label='t = %.2f s' % t[i])
        ax[0].axhline(0.0, color=INK, lw=0.8)
        ax[0].set_xlabel('s (m)'); ax[0].set_ylabel('j_l = (1 - alpha) u_l (m/s)'); ax[0].set_title('superficial liquid velocity, last snapshots', fontsize=9)
        ax[1].set_xlabel('s (m)'); ax[1].set_ylabel('alpha_g (-)'); ax[1].set_title('void fraction, last snapshots', fontsize=9)
        ax[0].legend(fontsize=7); ax[0].grid(alpha=0.3); ax[1].grid(alpha=0.3)
        fig.suptitle('%s: approach to liquid flow reversal in the upper riser; %s' % (lab, last), fontsize=9)
        fig.tight_layout(); fig.savefig(os.path.join(out, 'reversal_%s.png' % lab), dpi=130); plt.close(fig)
        print(lab, 'snapshots', len(t), 'min u_l %.4f max u_l %.4f' % (float(np.nanmin(f['ul_m_s'])), float(np.nanmax(f['ul_m_s']))), last)


if __name__ == '__main__':
    main()
