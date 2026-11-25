"""Round 21: report figures (DOE 2x2 time scheme x spatial reconstruction, BDF2 temporal order, refinement).

usage: r21_figures.py OUT_DIR RUNS_DIR DOE_JSON TEMPORAL_ORDER_JSON [REFINEMENT_JSON]

  doe_inlet_pressure.png   inlet pressure over the last established cycle, A-D aligned at the seal
  doe_effects.png          main effects E_t, E_h and interaction E_th (percent of A) per response
  doe_convergence.png      period and Poincare return per cycle (approach to the limit cycle), A-D
  bdf2_temporal_order.png  error at the final time against the fixed step, BE and BDF2, fixtures G1-G3
  refinement_period.png    period against dt_max (N51) and N (dt 0.0625) for the schemes run (if given)
"""
import csv, json, math, os, sys
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

COL = {'A': '#2a78d6', 'B': '#eb6834', 'C': '#1baf8f', 'D': '#eda200'}
NAME = {'A': 'A: Euler + Roe', 'B': 'B: BDF2 + Roe', 'C': 'C: Euler + MUSCL', 'D': 'D: BDF2 + MUSCL'}
INK = '#52514e'; GRID = '#d9d8d4'


def style(a):
    a.grid(color=GRID, lw=0.5); a.spines['top'].set_visible(False); a.spines['right'].set_visible(False)
    a.tick_params(colors=INK, labelsize=8)


def rd(p, cols):
    with open(p) as f:
        r = csv.reader(f); h = [c.strip() for c in next(r)]; idx = [h.index(c) for c in cols]; out = [[] for _ in cols]
        for l in r:
            try:
                v = [float(l[i]) for i in idx]
            except (ValueError, IndexError):
                continue
            for a, b in zip(out, v):
                a.append(b)
    return out


def main():
    outd, runs, doej, toj = sys.argv[1:5]
    refj = sys.argv[5] if len(sys.argv) > 5 else None
    os.makedirs(outd, exist_ok=True)
    d = json.load(open(doej)); R = d['runs']
    # 1. inlet pressure over the last established cycle
    fig, a = plt.subplots(figsize=(8.2, 3.6))
    for k in 'ABCD':
        cy = R[k]['cycles'][-1]; t0 = cy['t_seal_s']; t1 = t0 + cy['period_s']
        t, p = rd(os.path.join(runs, R[k]['run'], 'boundary_conditions.csv'), ['time_s', 'p_in_face_Pa'])
        xs = [ti - t0 for ti in t if t0 <= ti <= t1]; ys = [pi / 1e5 for ti, pi in zip(t, p) if t0 <= ti <= t1]
        a.plot(xs, ys, color=COL[k], lw=1.6, label='%s (T = %.2f s)' % (NAME[k], cy['period_s']))
    a.set_xlabel('tempo desde o selo (s)', color=INK); a.set_ylabel('pressão na entrada (bar)', color=INK); style(a)
    a.legend(fontsize=8, frameon=False, loc='center left', bbox_to_anchor=(1.01, 0.5))
    fig.tight_layout(); fig.savefig(os.path.join(outd, 'doe_inlet_pressure.png'), dpi=140); plt.close(fig)
    # 2. effects
    E = d['effects']
    keys = [('period_s', 'período'), ('p_in_amplitude_bar', 'amplitude de p'), ('x_max_m', 'penetração x máx.'),
            ('stage_formation_s', 'formação'), ('stage_production_s', 'produção'), ('stage_penetration_s', 'penetração do gás'),
            ('stage_blowdown_s', 'blowdown'), ('mdot_g_out_max_kg_s', 'pico de gás'), ('alpha_riser_max', 'α máx. riser'),
            ('froude_riser_max', 'Fr máx. riser')]
    keys = [k for k in keys if k[0] in E]
    fig, a = plt.subplots(figsize=(8.2, 0.36 * len(keys) * 3 / 2 + 1.2))
    w = 0.26
    for j, (eff, lab, c) in enumerate([('E_t_rel_A', 'E_t (Euler → BDF2)', '#4b3fb8'), ('E_h_rel_A', 'E_h (Roe 1ª ordem → MUSCL)', '#1baf8f'),
                                       ('E_th_rel_A', 'E_th (interação)', '#a3a19b')]):
        ys = [i + (j - 1) * w for i in range(len(keys))]
        a.barh(ys, [100 * E[k][eff] for k, _ in keys], height=w * 0.9, color=c, label=lab, edgecolor='white', linewidth=1)
    a.set_yticks(range(len(keys))); a.set_yticklabels([l for _, l in keys], fontsize=8); a.invert_yaxis()
    a.axvline(0, color=INK, lw=0.8); a.set_xlabel('efeito (% do valor de A)', color=INK); style(a)
    a.legend(fontsize=8, frameon=False, loc='lower center', bbox_to_anchor=(0.5, 1.0), ncol=3)
    fig.tight_layout(); fig.savefig(os.path.join(outd, 'doe_effects.png'), dpi=140); plt.close(fig)
    # 3. approach to the limit cycle
    fig, ax = plt.subplots(1, 2, figsize=(10.4, 3.4))
    for k in 'ABCD':
        cy = R[k]['cycles']
        ax[0].plot(range(1, len(cy) + 1), [c['period_s'] for c in cy], '-o', color=COL[k], lw=1.3, ms=3.5, label=NAME[k])
        ax[1].semilogy(range(1, len(cy) + 1), [max(c['poincare_return'], 1e-16) for c in cy], '-o', color=COL[k], lw=1.3, ms=3.5, label=NAME[k])
    ax[0].set_ylim(70.5, 74.5); ax[0].set_xlabel('ciclo', color=INK); ax[0].set_ylabel('período selo a selo (s)', color=INK)
    ax[1].axhline(5e-3, color=INK, lw=0.8, ls='--'); ax[1].text(1.2, 6.5e-3, 'critério 5·10⁻³', fontsize=7.5, color=INK)
    ax[1].set_xlabel('ciclo', color=INK); ax[1].set_ylabel('retorno de Poincaré no selo', color=INK)
    for a in ax:
        style(a)
    h, l = ax[0].get_legend_handles_labels(); fig.legend(h, l, fontsize=8, frameon=False, ncol=4, loc='upper center')
    fig.tight_layout(rect=(0, 0, 1, 0.9)); fig.savefig(os.path.join(outd, 'doe_convergence.png'), dpi=140); plt.close(fig)
    # 4. BDF2 temporal order
    T = json.load(open(toj))
    pres = [p for p in ['G1', 'G2', 'G3'] if p in T and 'methods' in T[p]]
    titles = {'G1': 'G1: estado suave (0–15 s)', 'G2': 'G2: frente no oleoduto (64,7–69 s)', 'G3': 'G3: cruzamentos da frente do riser (99,7–101,1 s)'}
    fig, ax = plt.subplots(1, len(pres), figsize=(3.6 * len(pres), 3.4), squeeze=False)
    for j, p in enumerate(pres):
        a = ax[0][j]
        for m, c in [('BE', '#2a78d6'), ('BDF2', '#eb6834')]:
            rows = [r for r in T[p]['methods'].get(m, []) if 'e_U' in r]
            a.loglog([r['dt'] for r in rows], [r['e_U'] for r in rows], '-o', color=c, lw=1.4, ms=4, label='Euler implícito' if m == 'BE' else 'BDF2')
        rows = [r for r in T[p]['methods'].get('BE', []) if 'e_U' in r]
        if rows:
            x0 = rows[-1]['dt']; y0 = rows[-1]['e_U']
            xs = [rows[0]['dt'], x0]
            a.loglog(xs, [y0 * (x / x0) for x in xs], ':', color=INK, lw=0.8)
            a.loglog(xs, [0.3 * y0 * (x / x0) ** 2 for x in xs], '--', color=INK, lw=0.8)
        a.set_title(titles[p], fontsize=8.5, color=INK); a.set_xlabel('Δt fixo (s)', color=INK); style(a)
    ax[0][0].set_ylabel('erro máx. em U no tempo final (relativo)', color=INK)
    h, l = ax[0][0].get_legend_handles_labels()
    fig.legend(h + [plt.Line2D([], [], ls=':', color=INK), plt.Line2D([], [], ls='--', color=INK)], l + ['inclinação 1', 'inclinação 2'],
               fontsize=8, frameon=False, ncol=4, loc='upper center')
    fig.tight_layout(rect=(0, 0, 1, 0.88)); fig.savefig(os.path.join(outd, 'bdf2_temporal_order.png'), dpi=140); plt.close(fig)
    # 5. refinement of the period
    if refj and os.path.isfile(refj):
        F = json.load(open(refj))
        fig, ax = plt.subplots(1, 2, figsize=(10.4, 3.4))
        for k, pts in F.get('temporal', {}).items():
            pts = sorted(pts)
            ax[0].plot([p[0] for p in pts], [p[1] for p in pts], '-o', color=COL[k], lw=1.4, ms=4, label=NAME[k])
        for k, pts in F.get('spatial', {}).items():
            pts = sorted(pts)
            ax[1].plot([1.0 / p[0] for p in pts], [p[1] for p in pts], '-o', color=COL[k], lw=1.4, ms=4, label=NAME[k])
        ax[0].set_xlabel('Δt máximo (s), N = 51', color=INK); ax[1].set_xlabel('1/N (N células por trecho), Δt máx. 0,0625 s', color=INK)
        ax[0].set_ylabel('período (s)', color=INK)
        for a in ax:
            style(a); a.set_xlim(left=0)
        h, l = ax[0].get_legend_handles_labels(); h2, l2 = ax[1].get_legend_handles_labels()
        for hh, ll in zip(h2, l2):
            if ll not in l:
                h.append(hh); l.append(ll)
        fig.legend(h, l, fontsize=8, frameon=False, ncol=4, loc='upper center')
        fig.tight_layout(rect=(0, 0, 1, 0.9)); fig.savefig(os.path.join(outd, 'refinement_period.png'), dpi=140); plt.close(fig)
    print('figures written to', outd)


main()
