#!/usr/bin/env python3
"""Round 19: one severe-slugging cycle on the real geometry (pipeline + catenary riser).

usage: r19_cycle_animation.py RUN_DIR OUT.gif T0 T1 [STRIDE]

Reads only solver outputs: fields.csv (cell values at the snapshots; nothing is interpolated in
space or time), front.csv (tracked liquid front of the pipeline), riser_front.csv (tracked gas
penetration front of the riser) and boundary_conditions.csv (inlet pressure, per accepted step).
The centreline is rebuilt from the cell inclinations of fields.csv (x += ds cos(theta),
z += ds sin(theta)); the vertical scale of the drawing is exaggerated (stated on the figure).
Cells are coloured by the liquid holdup (one hue, light = gas, dark = liquid). Markers: tracked
fronts at the time of the snapshot (last accepted step at or before it).
Also writes OUT_frames.png (six snapshots of the cycle) and OUT_profiles.png (void-fraction
profiles of the riser around the gas penetration: the spatial jump of the tracked head).
"""
import re, sys, csv, bisect, math
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.collections import LineCollection
from matplotlib.animation import FuncAnimation, PillowWriter

INK = '#52514e'; ACC = '#eb6834'; ACC2 = '#eda200'
run, out, t0, t1 = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
stride = int(sys.argv[5]) if len(sys.argv) > 5 else 1


_E3 = re.compile('(?<=[0-9])([+-][0-9]{3})[ ]*$')


def num(x):
    """float of a Fortran field; three-digit exponents are printed without the letter (1.0-100)"""
    try:
        return float(x)
    except ValueError:
        return float(_E3.sub(lambda m: 'E' + m.group(1), x.strip()))


def rd(path, cols):
    with open(path) as f:
        r = csv.reader(f); h = [c.strip() for c in next(r)]; idx = [h.index(c) for c in cols]
        o = [[] for _ in idx]
        for l in r:
            try:
                v = [num(l[i]) for i in idx]
            except (ValueError, IndexError):
                continue
            for a, b in zip(o, v):
                a.append(b)
    return o


tf, s, th, al = rd(run + '/fields.csv', ['time_s', 's_m', 'theta_rad', 'alpha'])
blocks = {}
for i in range(len(tf)):
    blocks.setdefault(tf[i], []).append((s[i], th[i], al[i]))
times = sorted(blocks)
b0 = blocks[times[0]]
sc = [q[0] for q in b0]; thc = [q[1] for q in b0]
npipe = sum(1 for q in thc if q < 0)
dsp = sc[1] - sc[0]; dsr = sc[-1] - sc[-2]
w = [dsp] * npipe + [dsr] * (len(sc) - npipe)
# cell edges of the centreline
xe = [0.0]; ze = [0.0]
for i in range(len(sc)):
    xe.append(xe[-1] + w[i] * math.cos(thc[i])); ze.append(ze[-1] + w[i] * math.sin(thc[i]))
xj, zj = xe[npipe], ze[npipe]
xe = [q - xj for q in xe]; ze = [q - zj for q in ze]
segs = [[(xe[i], ze[i]), (xe[i + 1], ze[i + 1])] for i in range(len(sc))]
tfr, evf, xf = rd(run + '/front.csv', ['time_s', 'event', 'front_position_m'])
try:
    thd, hc, hp = rd(run + '/riser_front.csv', ['time_s', 'head_cell_from_junction', 'head_position_m'])
except Exception:
    thd, hc, hp = [], [], []
tb, pin = rd(run + '/boundary_conditions.csv', ['time_s', 'p_in_face_Pa'])
frames = [t for t in times if t0 <= t <= t1][::stride]
beta = -thc[0]


def along_pipe(d):   # point of the pipeline at distance d upstream of the junction
    return (-d * math.cos(beta), d * math.sin(beta))


def along_riser(d):  # point of the riser at arc length d from the junction
    acc = 0.0
    for i in range(npipe, len(sc)):
        if acc + w[i] >= d:
            f = (d - acc) / w[i]
            return (xe[i] + f * (xe[i + 1] - xe[i]), ze[i] + f * (ze[i + 1] - ze[i]))
        acc += w[i]
    return (xe[-1], ze[-1])


def draw(ax, t, title=True):
    ax[0].clear()
    hold = [1.0 - q[2] for q in blocks[t]]
    lc = LineCollection(segs, array=hold, cmap='Blues', clim=(0.0, 1.0), linewidths=7, capstyle='butt')
    ax[0].add_collection(lc)
    k = bisect.bisect_right(tfr, t) - 1
    if k >= 0 and xf[k] > 0:
        p = along_pipe(xf[k]); ax[0].plot([p[0]], [p[1]], marker='v', ms=9, color=ACC, mec='white', mew=1.2, zorder=5)
        ax[0].annotate('frente líquida %.2f m' % xf[k], p, textcoords='offset points', xytext=(0, 12), ha='center', fontsize=8, color=INK)
    if thd:
        k = bisect.bisect_right(thd, t) - 1
        if k >= 0 and hc[k] > 0:
            p = along_riser(hp[k]); ax[0].plot([p[0]], [p[1]], marker='o', ms=8, color=ACC2, mec='white', mew=1.2, zorder=5)
            ax[0].annotate('frente de gás %.2f m' % hp[k], p, textcoords='offset points', xytext=(-10, 0), ha='right', fontsize=8, color=INK)
    ax[0].plot([0], [0], marker='|', ms=16, color=INK)
    ax[0].set_xlim(min(xe) - 0.5, max(xe) + 1.0); ax[0].set_ylim(min(ze) - 1.0, max(ze) + 1.0)
    ax[0].set_xlabel('x (m)'); ax[0].set_ylabel('z (m) — escala vertical exagerada')
    if title:
        ax[0].set_title('t = %.1f s — holdup de líquido por célula (escuro = líquido)' % t, fontsize=10, color=INK)
    for sp in ('top', 'right'):
        ax[0].spines[sp].set_visible(False)
    return lc


fig, ax = plt.subplots(2, 1, figsize=(10, 6.2), gridspec_kw=dict(height_ratios=[2.3, 1]))
i0 = bisect.bisect_left(tb, t0 - 20); i1 = bisect.bisect_right(tb, t1 + 20)
ax[1].plot(tb[i0:i1], [q / 1e5 for q in pin[i0:i1]], color='#2a78d6', lw=1.6)
cur = ax[1].axvline(t0, color=ACC, lw=1.5)
ax[1].set_xlabel('tempo (s)'); ax[1].set_ylabel('pressão de entrada (bar)'); ax[1].grid(color='#d9d8d4', lw=0.5)
for sp in ('top', 'right'):
    ax[1].spines[sp].set_visible(False)
lc = draw(ax, frames[0]); cb = fig.colorbar(lc, ax=ax[0], fraction=0.025, pad=0.01); cb.set_label('holdup de líquido', fontsize=8)
fig.tight_layout()


def upd(t):
    draw(ax, t); cur.set_xdata([t, t])


anim = FuncAnimation(fig, upd, frames=frames, interval=110)
anim.save(out, writer=PillowWriter(fps=9), dpi=72)
plt.close(fig)
# six snapshots
sel = [frames[int(round(q * (len(frames) - 1)))] for q in (0.0, 0.2, 0.4, 0.6, 0.8, 1.0)]
fig, axs = plt.subplots(2, 3, figsize=(15, 6.6))
for k, t in enumerate(sel):
    a = axs[k // 3][k % 3]
    lc = draw([a], t, title=False); a.set_title('t = %.1f s' % t, fontsize=10, color=INK)
fig.tight_layout(); fig.savefig(out.replace('.gif', '_frames.png'), dpi=110); plt.close(fig)
# riser void-fraction profiles around the gas penetration (spatial structure of the head)
pen = [tfr[i] for i in range(len(tfr)) if evf[i] == 4 and t0 <= tfr[i] <= t1]
if pen:
    tp = pen[0]
    cand = [t for t in times if tp - 1.0 <= t <= tp + 12.0]
    pick = cand[::max(1, len(cand) // 6)][:7]
    fig, a = plt.subplots(figsize=(8.6, 4.2))
    sr = [sum(w[npipe:i]) + 0.5 * w[i] for i in range(npipe, len(sc))]
    cm = plt.get_cmap('Blues')
    for k, t in enumerate(pick):
        a.step(sr, [q[2] for q in blocks[t][npipe:]], where='mid', color=cm(0.35 + 0.65 * k / max(1, len(pick) - 1)), lw=1.6, label='t = %.1f s' % t)
        if thd:
            kk = bisect.bisect_right(thd, t) - 1
            if kk >= 0 and hc[kk] > 0:
                a.axvline(hp[kk], color=cm(0.35 + 0.65 * k / max(1, len(pick) - 1)), lw=0.8, ls=':')
    a.set_xlabel('distância da junção ao longo do riser (m)'); a.set_ylabel('fração de vazio (média da célula)')
    a.set_title('penetração do gás no riser (entrada em t = %.2f s); pontilhado: frente rastreada' % tp, fontsize=10, color=INK)
    a.grid(color='#d9d8d4', lw=0.5); a.legend(fontsize=8, frameon=False, ncol=2)
    for sp in ('top', 'right'):
        a.spines[sp].set_visible(False)
    fig.tight_layout(); fig.savefig(out.replace('.gif', '_profiles.png'), dpi=120); plt.close(fig)
print('frames', len(frames), 'from', frames[0], 'to', frames[-1], 'cells', npipe, len(sc) - npipe)
