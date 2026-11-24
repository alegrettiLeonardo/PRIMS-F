#!/usr/bin/env python3
"""Round 16: animation of the void fraction along pipe and riser with the closure of every pipe
cell (closure_selection='DYNAMIC_BURR'). 1D fields of the solver; nothing is interpolated in time.
Usage: regime_animation.py RUN_DIR OUT.gif T0 T1 DT [OUT_conservation.json]"""
import sys, csv, json, bisect
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.animation import FuncAnimation, PillowWriter
run, out, t0, t1, dt = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5])
blocks = {}
for r in csv.reader(open(run + '/fields.csv')):
    if r[0].strip() == 'time_s': continue
    blocks.setdefault(float(r[0]), []).append((float(r[1]), float(r[2]), float(r[3])))
times = sorted(blocks)
reg = [(float(r[1]), r[7].strip()) for r in csv.reader(open(run + '/regime.csv')) if r[0] != 'step']
rt = [x[0] for x in reg]
mon = list(csv.reader(open(run + '/monitor.csv'))); h = [x.strip() for x in mon[0]]; ip = h.index('p_riser_base_Pa')
mt = [float(r[0]) for r in mon[1:]]; mp_ = [float(r[ip]) / 1e5 for r in mon[1:]]
frames = [t for t in times if t0 <= t <= t1]
frames = frames[::max(1, int(round(dt / max(1e-9, (frames[1] - frames[0])))))]
fig, ax = plt.subplots(2, 1, figsize=(9, 6), gridspec_kw=dict(height_ratios=[2, 1]))
def draw(t):
    ax[0].clear(); ax[1].clear()
    b = blocks[t]; s = [x[0] for x in b]; a = [x[2] for x in b]
    pipe = [x for x in b if x[1] < 0]; npipe = len(pipe); ds = pipe[1][0] - pipe[0][0]
    k = min(max(bisect.bisect_right(rt, t) - 1, 0), len(reg) - 1); ids = reg[k][1]
    for i, x in enumerate(pipe):
        if i < len(ids) and ids[i] != '1':
            ax[0].axvspan(x[0] - ds / 2, x[0] + ds / 2, color='#eb6834', alpha=0.22, lw=0)
    ax[0].axvline(pipe[-1][0] + ds / 2, color='#52514e', lw=1, ls='--')
    ax[0].plot(s, a, color='#2a78d6', lw=2)
    ax[0].set_ylim(0, 1); ax[0].set_xlim(s[0], s[-1]); ax[0].set_ylabel('fração de vazio α'); ax[0].set_xlabel('posição s (m): oleoduto | riser')
    ax[0].set_title('t = %.1f s — faixa laranja: células do oleoduto com fechamento de deriva' % t, fontsize=10)
    ax[0].grid(alpha=.25)
    ax[1].plot(mt, mp_, color='#2a78d6', lw=1.5); ax[1].axvline(t, color='#eb6834', lw=1.5)
    ax[1].set_xlim(0, max(t1, t0 + 1)); ax[1].set_ylabel('p base (bar)'); ax[1].set_xlabel('tempo (s)'); ax[1].grid(alpha=.25)
anim = FuncAnimation(fig, draw, frames=frames, interval=120)
anim.save(out, writer=PillowWriter(fps=8), dpi=80)
draw(frames[len(frames) // 3]); fig.tight_layout(); fig.savefig(out.replace('.gif', '_frame.png'), dpi=120)
print('frames', len(frames), 'from', frames[0], 'to', frames[-1])
if len(sys.argv) > 6:
    c = [{k.strip(): v for k, v in r.items()} for r in csv.DictReader(open(run + '/conservation.csv'))]
    e = lambda p: max(abs(float(r['M%s_kg' % p]) - float(c[0]['M%s_kg' % p]) - (float(r['M%s_in_integral_kg' % p]) - float(c[0]['M%s_in_integral_kg' % p]))
                          + (float(r['M%s_out_integral_kg' % p]) - float(c[0]['M%s_out_integral_kg' % p]))) for r in c)
    res = dict(run=run.split('/')[-1], steps=len(c), max_abs_liquid_balance_kg=e('l'), max_abs_gas_balance_kg=e('g'), Ml0_kg=float(c[0]['Ml_kg']), Mg0_kg=float(c[0]['Mg_kg']),
               max_residual_norm=max(float(r['residual_norm']) for r in c))
    json.dump(res, open(sys.argv[6], 'w'), indent=1); print(res)
