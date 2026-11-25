"""Round 20: figures of the report (solver outputs only).

usage: r20_figures.py FIG_DIR RUNS_R19 RUNS_R20 JOINT.json

 head_exit.png        gas head position and outlet gas mass flow over one established cycle, N51 and N101
                      with dt max 0.03125 s: cell average at the outlet (baseline) x liquid trace (TRACE)
 global_balance.png   cumulative residual of the independent global balance (liquid, gas, momentum)
 joint_convergence.png period against the effective time step for every mesh, with the joint fit
"""
import csv, json, math, re, sys, os
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt

COL = ['#2a78d6', '#eb6834', '#1baf8f', '#eda200', '#e87ba9', '#4b3fb8']
INK = '#52514e'
F, R19, R20, J = sys.argv[1:5]
os.makedirs(F, exist_ok=True)
_E3 = re.compile('(?<=[0-9])([+-][0-9]{3})[ ]*$')


def num(x):
    try:
        return float(x)
    except ValueError:
        return float(_E3.sub(lambda m: 'E' + m.group(1), x.strip()))


def rd(p, cols):
    o = [[] for _ in cols]
    with open(p) as f:
        r = csv.reader(f); h = [c.strip() for c in next(r)]; idx = [h.index(c) for c in cols]
        for l in r:
            try:
                v = [num(l[i]) for i in idx]
            except (ValueError, IndexError):
                continue
            for a, b in zip(o, v):
                a.append(b)
    return o


def style(a):
    a.grid(color='#d9d8d4', lw=0.5); a.spines['top'].set_visible(False); a.spines['right'].set_visible(False)


pairs = [('N51', R19 + '/B19_N51_dt0.03125', R20 + '/TRE_N51_dt0.03125_T500'), ('N101', R19 + '/B19_N101_dt0.03125', R20 + '/TRE_N101_dt0.03125_T500')]
fig, ax = plt.subplots(2, 2, figsize=(12, 6.4), sharex='col')
for j, (lab, b, t) in enumerate(pairs):
    tf, ev = rd(t + '/front.csv', ['time_s', 'event'])
    seals = [tf[i] for i in range(len(tf)) if ev[i] == 1]
    t0, t1 = seals[-3] + 40, seals[-2] + 5
    for k, (d, nm) in enumerate([(b, 'média da célula na saída (R19)'), (d2 := t, 'traço líquido na saída (TRACE)')]):
        th, hc, hp = rd(d + '/riser_front.csv', ['time_s', 'head_cell_from_junction', 'head_position_m'])
        xs = [(th[i], hp[i] if hc[i] > 0 else float('nan')) for i in range(len(th)) if t0 <= th[i] <= t1]
        ax[0][j].plot([x[0] for x in xs], [x[1] for x in xs], color=COL[k], lw=1.8, label=nm)
        tm, mg = rd(d + '/monitor.csv', ['time_s', 'mdot_g_out_kg_s'])
        ys = [(tm[i], mg[i] * 1e3) for i in range(len(tm)) if t0 <= tm[i] <= t1]
        ax[1][j].plot([y[0] for y in ys], [y[1] for y in ys], color=COL[k], lw=1.5)
    ax[0][j].axhline(12.546, color=INK, lw=0.8, ls='--')
    ax[0][j].text(t0 + 0.5, 12.0, 'topo do riser', fontsize=8, color=INK)
    ax[0][j].set_title('%s, Δt máx. 0,03125 s' % lab, fontsize=10, color=INK)
    ax[1][j].set_xlabel('tempo (s)')
    for a in ax[:, j]:
        style(a)
ax[0][0].set_ylabel('posição da frente de gás (m)'); ax[1][0].set_ylabel('vazão mássica de gás na saída (g/s)')
hh, ll = ax[0][0].get_legend_handles_labels(); fig.legend(hh, ll, fontsize=9, frameon=False, ncol=2, loc='upper center')
fig.tight_layout(rect=(0, 0, 1, 0.94)); fig.savefig(F + '/head_exit.png', dpi=130); plt.close(fig)

fig, ax = plt.subplots(1, 3, figsize=(13, 3.6))
for k, (d, nm) in enumerate([(R20 + '/TRE_N51_dt0.03125_T500', 'N51, Δt 0,03125, TRACE'), (R20 + '/E_N51_dt0.0625_T500', 'N51, Δt 0,0625, TRACE + dissolução'),
                             (R20 + '/TRE_N101_dt0.03125_T500', 'N101, Δt 0,03125, TRACE')]):
    t, l, g, p = rd(d + '/global_balance.csv', ['time_s', 'Ml_residual_cum_kg', 'Mg_residual_cum_kg', 'P_residual_cum_kg_m_s'])
    for a, v, u in zip(ax, (l, g, p), ('kg', 'kg', 'kg m/s')):
        a.plot(t, v, color=COL[k], lw=1.3, label=nm)
for a, nm in zip(ax, ('líquido: resíduo acumulado (kg)', 'gás: resíduo acumulado (kg)', 'momento: resíduo acumulado (kg m/s)')):
    a.set_title(nm, fontsize=10, color=INK); a.set_xlabel('tempo (s)'); style(a)
    a.ticklabel_format(axis='y', style='sci', scilimits=(0, 0))
hh, ll = ax[0].get_legend_handles_labels(); fig.legend(hh, ll, fontsize=8.5, frameon=False, ncol=3, loc='upper center')
fig.tight_layout(rect=(0, 0, 1, 0.88)); fig.savefig(F + '/global_balance.png', dpi=130); plt.close(fig)

j = json.load(open(J))
fig, a = plt.subplots(figsize=(8.6, 4.4))
ns = sorted({p['N'] for p in j['points']})
b = j['best']
for k, n in enumerate(ns):
    pp = sorted([p for p in j['points'] if p['N'] == n], key=lambda q: q['dt_eff'])
    a.plot([p['dt_eff'] for p in pp], [p['T'] for p in pp], 'o', ms=6, color=COL[k], label='N = %d' % n)
    a.errorbar([p['dt_eff'] for p in pp], [p['T'] for p in pp], yerr=[[p['T'] - p['T_min'] for p in pp], [p['T_max'] - p['T'] for p in pp]], fmt='none', ecolor=COL[k], lw=1)
    xs = [0, 0.125]
    a.plot(xs, [b['T_inf'] + b['C_h'] * (1.0 / n) ** b['p'] + b['C_t_s_per_s'] * x for x in xs], color=COL[k], lw=1, ls='--')
a.axhspan(j['envelope_T_inf_s'][0], j['envelope_T_inf_s'][1], color='#d9d8d4', alpha=0.5, lw=0)
a.text(0.002, j['envelope_T_inf_s'][1] + 0.05, 'envelope de T∞: %.1f–%.1f s' % tuple(j['envelope_T_inf_s']), fontsize=8, color=INK)
a.set_xlabel('Δt efetivo (tempo simulado / passos aceitos) (s)'); a.set_ylabel('período (s)'); a.set_xlim(left=0); style(a)
a.legend(fontsize=8, frameon=False, loc='center left', bbox_to_anchor=(1.01, 0.5))
fig.tight_layout(); fig.savefig(F + '/joint_convergence.png', dpi=130); plt.close(fig)
print('figures written to', F)
