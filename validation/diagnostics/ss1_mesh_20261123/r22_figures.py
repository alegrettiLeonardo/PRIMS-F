"""Round 22: report figures. Every figure is drawn from solver outputs and from the JSON files of the round-22
analysis tools; a figure whose inputs are missing is skipped (listed on stdout).

usage: r22_figures.py OUT_DIR ANALYSIS_DIR RUNS_DIR SS_BARO_RUN_DIR SS_ISO_RUN_DIR

  eos_density.png          gas density against pressure: dissertation barotropic, Burr isothermal (isentropic for reference)
  steady_states.png        stationary profiles of both EOS with the values printed by Balino, Burr & Nemoto (2010)
  doe23_effects.png        main effects and interactions of the 2^3 design, per response (percent of the mean)
  doe23_pressure.png       pressure at the riser base over the last established cycle, eight runs, with references
  doe23_stages.png         stage durations of the eight runs and of the published model
  outlet_flows.png         outlet superficial velocities over the last cycle (A, E, H)
  spacetime_<run>.png      void fraction, pressure and phase velocities in s-t (riser and last 8 m of pipeline)
  fronts_inventories.png   tracked fronts and gas/liquid inventories over the last cycle (A, E)
  momentum_balance.png     terms of the integrated riser momentum balance over the last cycle (A, E)
  compression.png          gas mass of the pipeline against the pressure of its gas, sealed stage (A, E): slope V_g/K
  refinement.png           period against dt_max and N for the isothermal schemes
  limiters.png             period, pressure excursion and largest void fraction per limiter
  bdf2_fallback.png        backward-Euler steps of the BDF2 runs by cause, and location of the positivity fallbacks
  comparison.png           period, pressure excursion and flooded length: experiment, published model, PRIMS-F
"""
import csv, json, math, os, sys
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import numpy as np

COL = {'A': '#2a78d6', 'B': '#eb6834', 'C': '#1baf8f', 'D': '#eda200', 'E': '#2a78d6', 'F': '#eb6834', 'G': '#1baf8f', 'H': '#eda200'}
NAME = {'A': 'A Euler/Roe', 'B': 'B BDF2/Roe', 'C': 'C Euler/MUSCL', 'D': 'D BDF2/MUSCL',
        'E': 'E Euler/Roe', 'F': 'F BDF2/Roe', 'G': 'G Euler/MUSCL', 'H': 'H BDF2/MUSCL'}
INK = '#52514e'; GRID = '#d9d8d4'; BARO = '#7a5cc2'; ISO = '#1baf8f'; REFC = '#52514e'
made, skipped = [], []


def style(a):
    a.grid(color=GRID, lw=0.5); a.spines['top'].set_visible(False); a.spines['right'].set_visible(False)
    a.tick_params(colors=INK, labelsize=8)


def save(fig, outd, name):
    fig.tight_layout(); fig.savefig(os.path.join(outd, name), dpi=140); plt.close(fig); made.append(name)


def load(p):
    return json.load(open(p)) if os.path.isfile(p) else None


def table(path):
    return np.genfromtxt(path, delimiter=',', names=True)


def main():
    outd, an, runs, ssb, ssi = sys.argv[1:6]
    os.makedirs(outd, exist_ok=True)
    doe = load(os.path.join(an, 'doe23.json'))
    phys = {k: load(os.path.join(an, 'phys_%s.json' % k)) for k in 'ABCDEFGH'}
    # ---- 1. EOS
    p = np.linspace(1.0e5, 3.3e5, 200); Kb, Ki = 343.0 ** 2, 287.0 * 293.25
    fig, ax = plt.subplots(1, 2, figsize=(9.0, 3.4))
    ax[0].plot(p / 1e5, p / Kb, color=BARO, lw=1.8, label='dissertação: ρ = p/C_g², C_g = 343 m/s')
    ax[0].plot(p / 1e5, p / Ki, color=ISO, lw=1.8, label='Burr: ρ = p/(R T), T = 293,25 K')
    pref = 2.08e5; ax[0].plot(p / 1e5, pref / Ki * (p / pref) ** (1 / 1.4), color=REFC, lw=1.0, ls=':', label='isentrópico por p = 2,08 bar (não implementado)')
    ax[0].axvspan(2.08, 3.06, color=GRID, alpha=0.5, lw=0)
    ax[0].text(2.57, 1.15, 'faixa do ciclo SS1', ha='center', fontsize=7.5, color=INK)
    ax[0].set_xlabel('pressão (bar)', color=INK); ax[0].set_ylabel('densidade do gás (kg/m³)', color=INK); style(ax[0]); ax[0].legend(fontsize=7.5, frameon=False)
    ax[1].bar(['dp/dρ (m²/s²)\n÷ 10⁵', 'c = √(dp/dρ)\n(m/s) ÷ 100', 'ρ a 2,08 bar\n(kg/m³)'], [Kb / 1e5, 3.43, 2.08e5 / Kb], width=0.36, color=BARO, align='edge', label='dissertação')
    ax[1].bar([0.38, 1.38, 2.38], [Ki / 1e5, math.sqrt(Ki) / 100, 2.08e5 / Ki], width=0.36, color=ISO, align='edge', label='Burr isotérmico')
    for x, v in zip([0.18, 1.18, 2.18], [Kb / 1e5, 3.43, 2.08e5 / Kb]):
        ax[1].text(x, v + 0.03, ('%.3f' % v).replace('.', ','), ha='center', fontsize=7.5, color=INK)
    for x, v in zip([0.56, 1.56, 2.56], [Ki / 1e5, math.sqrt(Ki) / 100, 2.08e5 / Ki]):
        ax[1].text(x, v + 0.03, ('%.3f' % v).replace('.', ','), ha='center', fontsize=7.5, color=INK)
    style(ax[1]); ax[1].legend(fontsize=7.5, frameon=False); ax[1].tick_params(labelsize=7.5)
    save(fig, outd, 'eos_density.png')
    # ---- 2. steady states
    try:
        fig, ax = plt.subplots(1, 3, figsize=(11.0, 3.3))
        for d, c, lab in ((ssb, BARO, 'dissertação (barotrópica)'), (ssi, ISO, 'Burr isotérmica')):
            f = table(os.path.join(d, 'fields.csv')); q = f[f['time_s'] == f['time_s'].max()]
            n = len(np.unique(q['s_m'])); q = q[-n:]
            ax[0].plot(q['s_m'], q['p_Pa'] / 1e5, color=c, lw=1.6, label=lab)
            ax[1].plot(q['s_m'], q['alpha'], color=c, lw=1.6)
            ax[2].plot(q['s_m'], q['alpha'] * q['ug_m_s'], color=c, lw=1.6)
        ax[0].plot([57.4], [3.02], 'o', color=REFC, ms=5, label='BBN 2010, caso 2')
        ax[1].plot([28.7, 57.4, 57.4 + 12.546], [0.558, 0.0381, 0.0526], 'o', color=REFC, ms=5)
        ax[2].plot([57.4, 57.4 + 12.546], [0.0373, 0.0541], 'o', color=REFC, ms=5)
        for a, yl in zip(ax, ('pressão (bar)', 'fração de vazio', 'j_g (m/s)')):
            a.set_xlabel('s (m)', color=INK); a.set_ylabel(yl, color=INK); style(a); a.axvline(57.4, color=GRID, lw=0.8)
        ax[0].legend(fontsize=7.5, frameon=False)
        save(fig, outd, 'steady_states.png')
    except Exception as ex:
        skipped.append('steady_states.png (%s)' % ex)
    # ---- 3. effects
    if doe and doe.get('effects'):
        E = doe['effects']
        keys = [('period_s', 'período'), ('p_riser_base_amplitude_bar', 'excursão de p na base'), ('x_max_m', 'comprimento alagado'),
                ('alpha_max', 'α máx.'), ('froude_max', 'Fr máx.'), ('stage_blowdown_s', 'blowdown'), ('mdot_g_out_max_kg_s', 'pico de gás'),
                ('mdot_l_out_max_kg_s', 'pico de líquido'), ('Mg_mean_kg', 'inventário de gás'), ('cpu_seconds', 'custo (CPU)')]
        keys = [k for k in keys if k[0] in E]
        names = ['t', 'h', 'e', 'th', 'te', 'he', 'the']
        labs = ['t', 'h', 'e', 't×h', 't×e', 'h×e', 't×h×e']
        fig, axs = plt.subplots(2, 5, figsize=(13.5, 5.2)); axs = axs.ravel()
        for a, (k, lab) in zip(axs, keys):
            v = [100 * E[k][n] / E[k]['mean'] for n in names]
            a.bar(range(7), v, color=['#2a78d6', '#1baf8f', '#7a5cc2', GRID, GRID, GRID, GRID], width=0.7)
            sp = 100 * E[k].get('max_cycle_spread', 0) / abs(E[k]['mean'])
            if sp > 0:
                a.axhspan(-sp, sp, color='#eda200', alpha=0.18, lw=0)
            a.axhline(0, color=INK, lw=0.6); a.set_xticks(range(7)); a.set_xticklabels(labs, fontsize=7.5); style(a)
            a.set_title('%s (média %.4g)' % (lab, E[k]['mean']), fontsize=8.5, color=INK, loc='left')
        for a in axs[len(keys):]:
            a.axis('off')
        axs[0].set_ylabel('efeito (% da média)', color=INK, fontsize=8); axs[5].set_ylabel('efeito (% da média)', color=INK, fontsize=8)
        fig.suptitle('DOE 2³: efeitos de t = tempo (Euler → BDF2), h = espaço (1ª ordem → MUSCL), e = EOS (dissertação → Burr) e interações; faixa = maior dispersão ciclo a ciclo (não é variância de réplica)', fontsize=9, color=INK, x=0.01, ha='left')
        save(fig, outd, 'doe23_effects.png')
    else:
        skipped.append('doe23_effects.png (DOE incomplete)')
    # ---- 4. pressure over the last cycle and 5. stages
    if doe:
        R = doe['runs']
        fig, ax = plt.subplots(1, 2, figsize=(11.0, 3.6), sharey=True)
        for j, (grp, ttl) in enumerate((('ABCD', 'EOS da dissertação (barotrópica)'), ('EFGH', 'EOS de Burr (isotérmica)'))):
            for k in grp:
                ph = phys.get(k)
                if not ph or k not in R:
                    continue
                m = table(os.path.join(runs, R[k]['run'], 'monitor.csv')) if os.path.isdir(os.path.join(runs, R[k]['run'])) else None
                if m is None:
                    continue
                t0 = ph['events_s']['seal']; t1 = ph['events_s']['next_seal']; s = (m['time_s'] >= t0) & (m['time_s'] <= t1)
                ax[j].plot(m['time_s'][s] - t0, m['p_riser_base_Pa'][s] / 1e5, color=COL[k], lw=1.5, label='%s (último ciclo: %.2f s)' % (NAME[k], t1 - t0))
            ax[j].axhline(3.06, color=REFC, lw=0.8, ls=':'); ax[j].axhline(2.84, color=REFC, lw=0.8, ls=':')
            ax[j].text(24, 2.845, 'modelo BBN 2010: 2,84–3,06 bar (Fig. 19)', fontsize=7, color=INK, va='bottom')
            ax[j].axhline(2.55, color=REFC, lw=0.8, ls='--'); ax[j].text(24, 2.555, 'experimento: mínimo ≈ 2,55 bar (Fig. 10b)', fontsize=7, color=INK, va='bottom')
            ax[j].set_title(ttl, fontsize=9, color=INK, loc='left'); ax[j].set_xlabel('tempo desde o selo (s)', color=INK); style(ax[j]); ax[j].legend(fontsize=7, frameon=False, loc='lower center', bbox_to_anchor=(0.5, 0.12))
        ax[0].set_ylabel('pressão na base do riser (bar)', color=INK)
        save(fig, outd, 'doe23_pressure.png')
        st = [('stage_formation_s', 'formação', '#2a78d6'), ('stage_production_s', 'produção', '#1baf8f'), ('stage_penetration_s', 'penetração do gás', '#eda200'), ('stage_blowdown_s', 'blowdown', '#eb6834')]
        labs = [k for k in 'ABCDEFGH' if k in R and all(s[0] in R[k]['responses'] for s in st)]
        if labs:
            fig, a = plt.subplots(figsize=(9.4, 3.6))
            rows = [(k, [R[k]['responses'][s[0]] for s in st]) for k in labs] + [('BBN\n2010', [14.3, 47.3, 10.5, 8.3])]
            for i, (k, v) in enumerate(rows):
                left = 0
                for (key, lab, c), x in zip(st, v):
                    a.barh(i, x, left=left + 0.15, height=0.62, color=c, edgecolor='white', lw=1.5, label=lab if i == 0 else None)
                    a.text(left + x / 2, i, ('%.1f' % x).replace('.', ','), ha='center', va='center', fontsize=7.5, color='white')
                    left += x
                a.text(left + 0.8, i, ('%.2f s' % sum(v)).replace('.', ','), va='center', fontsize=8, color=INK)
            a.set_yticks(range(len(rows))); a.set_yticklabels([NAME.get(k, k) + (' · baro' if k in 'ABCD' else ' · iso' if k in 'EFGH' else '') for k, _ in rows], fontsize=8)
            a.invert_yaxis(); a.set_xlabel('duração (s)', color=INK); style(a); a.legend(fontsize=7.5, frameon=False, ncol=4, loc='lower center', bbox_to_anchor=(0.5, 1.0))
            a.set_xlim(0, 92)
            save(fig, outd, 'doe23_stages.png')
        # ---- outlet flows
        fig, ax = plt.subplots(1, 2, figsize=(10.0, 3.3))
        for k, c in (('A', BARO), ('E', ISO), ('H', '#eda200')):
            ph = phys.get(k)
            if not ph or k not in R or not os.path.isdir(os.path.join(runs, R[k]['run'])):
                continue
            m = table(os.path.join(runs, R[k]['run'], 'monitor.csv')); t0 = ph['events_s']['seal']; s = (m['time_s'] >= t0) & (m['time_s'] <= ph['events_s']['next_seal'])
            ax[0].plot(m['time_s'][s] - t0, m['jl_out_m_s'][s], color=c, lw=1.4, label=NAME[k] + (' · baro' if k in 'ABCD' else ' · iso'))
            ax[1].plot(m['time_s'][s] - t0, m['jg_out_m_s'][s], color=c, lw=1.4)
        ax[0].axhline(0.88, color=REFC, lw=0.8, ls=':'); ax[0].axhline(0.18, color=REFC, lw=0.8, ls=':'); ax[0].text(1, 0.885, 'BBN 2010: 0,18–0,88 m/s', fontsize=7, color=INK, va='bottom')
        ax[1].axhline(0.27, color=REFC, lw=0.8, ls=':'); ax[1].text(1, 0.272, 'BBN 2010: máx. 0,27 m/s', fontsize=7, color=INK, va='bottom')
        for a, yl in zip(ax, ('j_l na saída (m/s)', 'j_g na saída (m/s)')):
            a.set_xlabel('tempo desde o selo (s)', color=INK); a.set_ylabel(yl, color=INK); style(a)
        ax[0].legend(fontsize=7.5, frameon=False)
        save(fig, outd, 'outlet_flows.png')
        # ---- space-time diagrams
        for k in ('E', 'A'):
            ph = phys.get(k)
            if not ph or k not in R or not os.path.isdir(os.path.join(runs, R[k]['run'])):
                skipped.append('spacetime_%s.png' % k); continue
            f = table(os.path.join(runs, R[k]['run'], 'fields.csv')); t0 = ph['events_s']['seal']; t1 = ph['events_s']['next_seal']
            f = f[(f['time_s'] >= t0) & (f['time_s'] <= t1)]
            ts = np.unique(f['time_s']); s0 = f['s_m'][f['time_s'] == ts[0]]; n = len(s0); keep = s0 > 49.4
            def grid(col, scale=1.0):
                return np.array([f[col][f['time_s'] == t][-n:][keep] * scale for t in ts])
            fig, axs = plt.subplots(2, 2, figsize=(11.0, 6.2), sharex=True, sharey=True)
            for a, (col, sc, lab, cm) in zip(axs.ravel(), (('alpha', 1, 'fração de vazio', 'Blues_r'), ('p_Pa', 1e-5, 'pressão (bar)', 'Purples'),
                                                           ('ug_m_s', 1, 'u_g (m/s)', 'Greens'), ('ul_m_s', 1, 'u_l (m/s)', 'Oranges'))):
                g = grid(col, sc); lo, hi = np.percentile(g, [1.5, 98.5]) if col in ('ug_m_s', 'ul_m_s') else (g.min(), g.max())
                pc = a.pcolormesh(ts - t0, s0[keep] - 57.4, g.T, shading='nearest', cmap=cm, vmin=lo, vmax=hi)
                cb = fig.colorbar(pc, ax=a, pad=0.01); cb.ax.tick_params(labelsize=7); a.set_title(lab, fontsize=9, color=INK, loc='left')
                a.axhline(0, color='white', lw=0.8); a.tick_params(colors=INK, labelsize=8)
                for key in ('riser_full', 'penetration', 'head_out'):
                    if ph['events_s'].get(key):
                        a.axvline(ph['events_s'][key] - t0, color=INK, lw=0.6, ls=':')
            for a in axs[1]:
                a.set_xlabel('tempo desde o selo (s)', color=INK)
            for a in axs[:, 0]:
                a.set_ylabel('s − L_p (m): oleoduto < 0 < riser', color=INK, fontsize=8)
            fig.suptitle('%s%s: último ciclo estabelecido, campos 1D em s–t (linhas: riser sem gás, gás na base, frente no topo; cor das velocidades entre os percentis 1,5 e 98,5)' % (NAME[k], ' · baro' if k in 'ABCD' else ' · iso'), fontsize=9, color=INK, x=0.01, ha='left')
            save(fig, outd, 'spacetime_%s.png' % k)
        # ---- fronts and inventories, momentum balance, compression
        fig, axs = plt.subplots(1, 3, figsize=(12.5, 3.4))
        for k, c in (('A', BARO), ('E', ISO)):
            ph = phys.get(k)
            if not ph or k not in R or not os.path.isdir(os.path.join(runs, R[k]['run'])):
                continue
            rd = os.path.join(runs, R[k]['run']); t0 = ph['events_s']['seal']; t1 = ph['events_s']['next_seal']
            fr = table(os.path.join(rd, 'front.csv')); s = (fr['time_s'] >= t0) & (fr['time_s'] <= t1)
            axs[0].plot(fr['time_s'][s] - t0, -fr['front_position_m'][s], color=c, lw=1.4, label=NAME[k] + (' · baro' if k == 'A' else ' · iso'))
            rf = table(os.path.join(rd, 'riser_front.csv')); s = (rf['time_s'] >= t0) & (rf['time_s'] <= t1) & (rf['head_cell_from_junction'] > 0)
            axs[0].plot(rf['time_s'][s] - t0, rf['head_position_m'][s], color=c, lw=1.4, ls='--')
            m = table(os.path.join(rd, 'monitor.csv')); s = (m['time_s'] >= t0) & (m['time_s'] <= t1)
            axs[1].plot(m['time_s'][s] - t0, m['Mg_pipe_kg'][s] * 1e3, color=c, lw=1.4); axs[1].plot(m['time_s'][s] - t0, m['Mg_riser_kg'][s] * 1e3, color=c, lw=1.0, ls='--')
            axs[2].plot(m['time_s'][s] - t0, m['Ml_riser_kg'][s], color=c, lw=1.4)
        axs[0].axhline(0, color=INK, lw=0.6); axs[0].set_ylabel('posição (m): frente do oleoduto < 0 < frente do riser (- -)', color=INK, fontsize=7.5)
        axs[1].set_ylabel('massa de gás (g): oleoduto (—), riser (- -)', color=INK, fontsize=7.5); axs[2].set_ylabel('massa de líquido no riser (kg)', color=INK, fontsize=7.5)
        for a in axs:
            a.set_xlabel('tempo desde o selo (s)', color=INK); style(a)
        axs[0].legend(fontsize=7.5, frameon=False)
        save(fig, outd, 'fronts_inventories.png')
        fig, axs = plt.subplots(1, 2, figsize=(11.0, 3.5), sharey=True)
        for a, k in zip(axs, ('A', 'E')):
            ph = phys.get(k)
            if not ph:
                continue
            S = ph['series']; t = np.array(S['t']) - ph['events_s']['seal']
            for key, lab, c in (('gravity', 'gravidade', '#2a78d6'), ('friction', 'atrito', '#eb6834'), ('inertia', 'inércia temporal', '#1baf8f'), ('conv', 'convectivo', '#eda200')):
                a.plot(t, np.array(S[key]) / 1e5, color=c, lw=1.4, label=lab)
            a.plot(t, np.array(S['dp_cells']) / 1e5, color=INK, lw=0.9, ls=':', label='p(1ª célula) − p(última célula)')
            a.set_title(NAME[k] + (' · baro' if k == 'A' else ' · iso'), fontsize=9, color=INK, loc='left'); a.set_xlabel('tempo desde o selo (s)', color=INK); style(a)
        axs[0].set_ylabel('termos do balanço de momento do riser (bar)', color=INK, fontsize=8); axs[0].legend(fontsize=7.5, frameon=False, loc='center left')
        save(fig, outd, 'momentum_balance.png')
        fig, a = plt.subplots(figsize=(5.6, 3.6))
        for k, c, K in (('A', BARO, Kb), ('E', ISO, Ki)):
            ph = phys.get(k)
            if not ph or 'compression' not in ph:
                continue
            S = ph['series']; t = np.array(S['t']); s = (t >= ph['events_s']['seal']) & (t <= ph['events_s']['penetration'])
            pg = np.array(S['p_gas_pipe'])[s] / 1e5; mg = np.array(S['Mg_pipe'])[s] * 1e3
            a.plot(pg, mg, 'o', ms=2.5, color=c, label='%s: campos do solver' % (NAME[k] + (' · baro' if k == 'A' else ' · iso')))
            vg = ph['compression']['Vg_seal_m3']; a.plot(pg, pg * 1e5 * vg / K * 1e3, color=c, lw=1.0, label='p V_g / K, V_g = %.4f m³' % vg)
        a.set_xlabel('pressão do gás do oleoduto (bar)', color=INK); a.set_ylabel('massa de gás no oleoduto (g)', color=INK); style(a); a.legend(fontsize=7, frameon=False)
        save(fig, outd, 'compression.png')
    # ---- refinement
    ref = load(os.path.join(an, 'refinement.json'))
    if ref:
        fig, ax = plt.subplots(1, 2, figsize=(9.6, 3.4), sharey=True)
        nm = {'RE': 'Euler/Roe', 'RF': 'BDF2/Roe', 'RG': 'Euler/MUSCL', 'RH': 'BDF2/MUSCL'}
        cc = {'RE': '#2a78d6', 'RF': '#eb6834', 'RG': '#1baf8f', 'RH': '#eda200'}
        ref['temporal'] = {k: v for k, v in ref.get('temporal', {}).items() if k in nm}
        ref['spatial'] = {k: v for k, v in ref.get('spatial', {}).items() if k in nm}
        for sch, pts in sorted(ref.get('temporal', {}).items()):
            pts = sorted(pts); ax[0].plot([q[0] for q in pts], [q[1] for q in pts], '-o', color=cc.get(sch, INK), ms=4, lw=1.3, ls='--' if sch.startswith('R') else '-', label=nm.get(sch, sch))
        for sch, pts in sorted(ref.get('spatial', {}).items()):
            pts = sorted(pts)
            if len(pts) > 1:
                ax[1].plot([q[0] for q in pts], [q[1] for q in pts], '-o', color=cc.get(sch, INK), ms=4, lw=1.3, ls='--' if sch.startswith('R') else '-', label=nm.get(sch, sch))
        ax[0].set_xscale('log', base=2); ax[0].set_xticks([0.03125, 0.0625, 0.125]); ax[0].set_xticklabels(['0,03125', '0,0625', '0,125'])
        ax[0].set_xlabel('Δt máximo (s), N = 51, EOS de Burr', color=INK); ax[0].set_ylabel('período (s)', color=INK)
        ax[1].set_xticks([51, 101]); ax[1].set_xlabel('N (células por trecho), Δt máx. = 0,0625 s, EOS de Burr', color=INK)
        ax[0].axhline(80.4, color=REFC, lw=0.8, ls=':'); ax[1].axhline(80.4, color=REFC, lw=0.8, ls=':'); ax[1].text(52, 80.43, 'modelo BBN 2010: 80,4 s', fontsize=7, color=INK, va='bottom')
        for a in ax:
            style(a)
        ax[0].legend(fontsize=7.5, frameon=False)
        save(fig, outd, 'refinement.png')
    else:
        skipped.append('refinement.png')
    # ---- limiters
    lim = load(os.path.join(an, 'limiters.json'))
    if lim:
        R = lim['runs']; order = [k for k in ('baro MINMOD', 'baro VANLEER', 'baro MC', 'iso MINMOD', 'iso VANLEER', 'iso MC') if k in R]
        fig, ax = plt.subplots(1, 3, figsize=(11.0, 3.2))
        for a, (q, lab) in zip(ax, (('period_s', 'período (s)'), ('p_in_amplitude_bar', 'excursão de p na entrada (bar)'), ('alpha_max', 'α máx. no riser'))):
            v = [R[k].get(q, float('nan')) for k in order]
            a.bar(range(len(order)), v, color=[BARO if k.startswith('baro') else ISO for k in order], width=0.62)
            for i, x in enumerate(v):
                if x == x:
                    a.text(i, x, ('%.4g' % x).replace('.', ','), ha='center', va='bottom', fontsize=7.5, color=INK)
            a.set_xticks(range(len(order))); a.set_xticklabels([k.replace(' ', '\n') for k in order], fontsize=7); a.set_ylabel(lab, color=INK, fontsize=8); style(a)
            lo = min(x for x in v if x == x); hi = max(x for x in v if x == x); a.set_ylim(lo - 0.6 * (hi - lo + 1e-9) - 0.02 * abs(lo), hi + 0.25 * (hi - lo + 1e-9) + 0.01 * abs(hi))
        save(fig, outd, 'limiters.png')
    else:
        skipped.append('limiters.png')
    # ---- BDF2 fallback
    if doe:
        R = doe['runs']; rows = []
        for k in 'BDFH':
            if k not in R or not os.path.isdir(os.path.join(runs, R[k]['run'])):
                continue
            st = dict(l.strip().split('=', 1) for l in open(os.path.join(runs, R[k]['run'], 'run_status.txt')) if '=' in l)
            hist = os.path.join(runs, R[k]['run'], 'bdf2_history.csv'); cells = []
            if os.path.isfile(hist) and os.path.getsize(hist) > 100:
                h = table(hist); cells = list(np.atleast_1d(h['cell']))
            rows.append((k, st, cells))
        if rows:
            fig, ax = plt.subplots(1, 2, figsize=(10.5, 3.3))
            keys = [('bdf2_event_restarts', 'eventos de frente/junção', '#2a78d6'), ('bdf2_positivity_restarts', 'história não positiva', '#eb6834'), ('bdf2_failure_restarts', 'após rejeição', '#eda200')]
            for i, (k, st, cells) in enumerate(rows):
                tot = float(st.get('bdf2_steps', 0)) + float(st.get('bdf2_backward_euler_steps', 0)); left = 0
                for key, lab, c in keys:
                    x = 100 * float(st.get(key, 0)) / max(tot, 1)
                    ax[0].barh(i, x, left=left, height=0.6, color=c, edgecolor='white', lw=1.2, label=lab if i == 0 else None); left += x
                ax[0].text(left + 0.05, i, ('%.2f %%' % left).replace('.', ','), va='center', fontsize=8, color=INK)
                if cells:
                    ax[1].hist(np.array(cells) - 2, bins=np.arange(0.5, 103.5, 1), histtype='step', color=COL[k], lw=1.3, ls='-' if k in 'BD' else '--', label=NAME[k] + (' · baro' if k in 'BD' else ' · iso'))
            ax[0].set_yticks(range(len(rows))); ax[0].set_yticklabels([NAME[k] + (' · baro' if k in 'BD' else ' · iso') for k, _, _ in rows], fontsize=8); ax[0].invert_yaxis()
            ax[0].set_xlabel('passos em Euler implícito (% dos passos aceitos)', color=INK); style(ax[0]); ax[0].legend(fontsize=7.5, frameon=False, loc='lower right')
            ax[1].axvline(51.5, color=GRID, lw=1.0); ax[1].set_xlim(40, 62); ax[1].set_xlabel('célula física da história não positiva (junção entre 51 e 52)', color=INK); ax[1].set_ylabel('recuos', color=INK); style(ax[1]); ax[1].legend(fontsize=7.5, frameon=False)
            save(fig, outd, 'bdf2_fallback.png')
    # ---- comparison
    cmpj = load(os.path.join(an, 'comparison.json'))
    if cmpj:
        fig, ax = plt.subplots(1, 3, figsize=(11.5, 3.4))
        rows = cmpj['rows']
        for a, (q, lab) in zip(ax, (('period_s', 'período (s)'), ('amplitude_bar', 'excursão de p na base (bar)'), ('x_max_m', 'comprimento alagado (m)'))):
            names = [r['name'] for r in rows if r.get(q) is not None]; v = [r[q] for r in rows if r.get(q) is not None]
            cols = [r.get('color', INK) for r in rows if r.get(q) is not None]
            a.barh(range(len(v)), v, color=cols, height=0.62)
            for i, x in enumerate(v):
                a.text(x, i, ' ' + ('%.4g' % x).replace('.', ','), va='center', fontsize=7.5, color=INK)
            a.set_yticks(range(len(v))); a.set_yticklabels(names, fontsize=7.5); a.invert_yaxis(); a.set_xlabel(lab, color=INK); style(a); a.set_xlim(0, max(v) * 1.18)
        save(fig, outd, 'comparison.png')
    else:
        skipped.append('comparison.png')
    print('made:', ' '.join(made)); print('skipped:', ' '.join(skipped) if skipped else '-')


main()
