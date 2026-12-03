#!/usr/bin/env python3
"""R27.8 scientific plots, from real run/linearisation data only (no synthetic curves).

usage: r278_plots.py OUTDIR PLOT [PLOT ...]
PLOT in: spectrum modes curve oscfront voidmap:RUN[:T0:T1] growth compare perf
Every figure states its source files in the footer. Categorical colours: Okabe-Ito, fixed order, never cycled.
"""
import csv, glob, json, math, os, sys

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402

REPO = '/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123'
RES = '/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123'
AUD = f'{REPO}/audits/r27_8_upstream_regime_five_regime_stability'
EVD = f'{REPO}/validation/diagnostics/ss1_mesh_20261123/evidence/r278'
LIN = f'{RES}/r278/linmap'
COL = ['#0072B2', '#E69F00', '#009E73', '#D55E00', '#CC79A7', '#56B4E9', '#000000']
plt.rcParams.update({'font.size': 9, 'axes.grid': True, 'grid.color': '#dddddd', 'grid.linewidth': 0.5,
                     'axes.spines.top': False, 'axes.spines.right': False, 'lines.linewidth': 1.4,
                     'legend.frameon': False, 'figure.dpi': 120})


def save(fig, out, name, src):
    fig.text(0.01, -0.04, 'dados: ' + src, fontsize=6, color='#666666', ha='left', va='top')
    fig.savefig(f'{out}/{name}.png', bbox_inches='tight')
    plt.close(fig)
    print('wrote', name)


def rcsv(path):
    with open(path) as f:
        return list(csv.DictReader(f))


def cols(path, names, t0=None, t1=None):
    rows = rcsv(path)
    out = {n: np.array([float(r[n]) for r in rows]) for n in names}
    if t0 is not None:
        m = (out['time_s'] >= t0) & (out['time_s'] <= t1)
        out = {k: v[m] for k, v in out.items()}
    return out


# ---------------------------------------------------------------------------------------------------- spectrum
def spectrum(out):
    rows = [r for r in rcsv(f'{AUD}/GLOBAL_EIGENVALUE_ANALYSIS.csv') if r['operator'] == 'JFULL'
            and r['run'].startswith('L8_')]
    fig, ax = plt.subplots(1, 2, figsize=(10, 4))
    cases = ['T3C17', 'T4C20', 'T3C02', 'T3C11']
    lab = {'T3C17': 'T3C17 (OSC exp.)', 'T4C20': 'T4C20 (STABLE exp.)', 'T3C02': 'T3C02 (SS1 exp.)',
           'T3C11': 'T3C11 (SS3 exp.)'}
    for i, c in enumerate(cases):
        rr = [r for r in rows if r['run'] == f'L8_{c}_N51']
        if not rr:
            continue
        ax[0].scatter([float(r['re_1_s']) for r in rr], [float(r['im_1_s']) for r in rr], s=22, color=COL[i],
                      label=lab[c], zorder=3)
    ax[0].axvline(0, color='#444444', lw=0.8)
    ax[0].set_xlabel('Re λ (1/s)'); ax[0].set_ylabel('Im λ (rad/s)')
    ax[0].set_title('(a) três autovalores mais à direita, J_FULL, N51')
    ax[0].legend(loc='center left', fontsize=7)
    for i, c in enumerate(['T3C17', 'T4C20']):
        h, s = [], []
        for n in (51, 101, 201):
            rr = [r for r in rows if r['run'] == f'L8_{c}_N{n}' and r['rank'] == '1']
            if rr:
                h.append(1.0 / n); s.append(float(rr[0]['re_1_s']))
        if len(s) == 3:
            p = math.log2((s[0] - s[1]) / (s[1] - s[2]))
            si = s[2] + (s[2] - s[1]) / (2 ** p - 1)
            ax[1].plot([0] + h[::-1], [si] + s[::-1], ls=':', color=COL[i], lw=1.0)
            ax[1].scatter([0], [si], marker='D', s=24, color=COL[i], facecolors='white', zorder=3)
            ax[1].annotate(f'σ∞ = {si:+.2e} (p = {p:.2f})', (0, si), xytext=(6, 6 if si > 0 else -12),
                           textcoords='offset points', fontsize=7)
        ax[1].plot(h, s, marker='o', ms=5, color=COL[i], label=lab[c])
    ax[1].axhline(0, color='#444444', lw=0.8)
    ax[1].set_xlabel('h ∝ 1/N (células por segmento)'); ax[1].set_ylabel('σ = Re λ₁ (1/s)')
    ax[1].set_title('(b) convergência do par dominante com a malha')
    ax[1].legend(loc='center right', fontsize=7)
    save(fig, out, 'spectrum_mesh', 'GLOBAL_EIGENVALUE_ANALYSIS.csv (L8_*: J_FULL do controle C5, estacionário de Newton)')


# ---------------------------------------------------------------------------------------------------- modes
def modes(out):
    # mode.csv written by r278_top_boundary.py (lin8t.sh): per cell |x|^2 fraction and d lambda/d eps of its rows
    fig, ax = plt.subplots(2, 2, figsize=(10, 6), sharex=True)
    for j, c in enumerate(['T3C17', 'T4C20']):
        for i, n in enumerate((51, 101, 201)):
            p = f'{LIN}/L8T_{c}_N{n}.mode.csv'
            if not os.path.exists(p):
                continue
            rr = rcsv(p)
            x = np.array([float(r['x_norm']) for r in rr])
            nseg = np.array([n] * len(rr), dtype=float)  # cells per segment (pipe = riser = N)
            dens = np.array([float(r['x2_frac']) for r in rr]) * nseg
            sens = np.array([float(r['dlam_re']) for r in rr]) * nseg
            ax[0, j].plot(x, dens, color=COL[i], label=f'N{n}', lw=1.1)
            ax[1, j].plot(x, sens, color=COL[i], label=f'N{n}', lw=1.1)
        for a in ax[:, j]:
            a.axvline(1, color='#444444', lw=0.8)
            a.legend(fontsize=7)
        ax[0, j].set_title(f'({"ab"[j]}) {c}: densidade de |x|² do modo dominante')
        ax[1, j].set_title(f'({"cd"[j]}) {c}: densidade de Re dλ/dε por célula')
        ax[0, j].set_ylabel('|x|² por unidade de comprimento normalizado')
        ax[1, j].set_ylabel('Re dλ/dε × N (1/s)')
        ax[1, j].set_xlabel('posição normalizada (0–1 oleoduto, 1–2 riser)')
    save(fig, out, 'mode_shapes_mesh', 'r278/linmap/L8T_{T3C17,T4C20}_N{51,101,201}.mode.csv '
         '(r278_top_boundary.py, J_FULL, autovetores direito/esquerdo)')


# ---------------------------------------------------------------------------------------------------- curve
def curve(out):
    rows = rcsv(f'{EVD}/data/curve_continuity_K8_T3C11_572s.csv')
    fig, ax = plt.subplots(1, 2, figsize=(10, 3.8))
    for i, m in enumerate(['LEGACY', 'FROZEN']):
        rr = [r for r in rows if r['mode'] == m and float(r['maxerr_r1']) > 0]
        ax[0].loglog([float(r['M']) for r in rr], [float(r['maxerr_r1']) for r in rr], marker='o', ms=4,
                     color=COL[i], label=m)
        rr = [r for r in rows if r['mode'] == m]
        ax[1].semilogx([float(r['M']) for r in rr], [float(r['jump_ratio_r1']) for r in rr], marker='o', ms=4,
                       color=COL[i], label=m)
    ax[0].set_xlabel('M (sub-passos RK4 da curva)'); ax[0].set_ylabel('max |r1 − r1_ref| (resíduo H7)')
    ax[0].set_title('(a) erro contra FROZEN M = 4096')
    ax[1].set_yscale('log'); ax[1].axhline(1, color='#444444', lw=0.8)
    ax[1].set_xlabel('M'); ax[1].set_ylabel('max|Δr1| / mediana|Δr1|')
    ax[1].set_title('(b) salto do resíduo H7 em p_L1 (1 = contínuo)')
    for a in ax:
        a.legend(fontsize=7)
    save(fig, out, 'integral_curve_continuity', 'evidence/r278/data/curve_continuity_K8_T3C11_572s.csv '
         '(r278_curve_cont.py, 401 pontos em p_L1 no estado aceito de K8_T3C11 em 572 s)')


# ---------------------------------------------------------------------------------------------------- oscfront
def oscfront(out):
    names = ['time_s', 'p_riser_base_Pa', 'mdot_g_base_kg_s', 'mdot_l_base_kg_s', 'Ml_riser_kg']
    a = cols(f'{RES}/r277/runs/C5_T3C17_OSC/monitor.csv', names)
    b = cols(f'{RES}/r277/runs/V5X_T3C17_OSC_600/monitor.csv', names)
    m = b['time_s'] > a['time_s'][-1]
    d = {k: np.concatenate([a[k], b[k][m]]) for k in names}
    fig, ax = plt.subplots(3, 1, figsize=(10, 6.5), sharex=True)
    ax[0].plot(d['time_s'], d['p_riser_base_Pa'] / 1e5, color=COL[0])
    ax[0].set_ylabel('p base do riser (bar)')
    ax[1].plot(d['time_s'], d['mdot_g_base_kg_s'] * 1e3, color=COL[1])
    ax[1].set_ylabel('ṁ_g na base (g/s)')
    ax[2].plot(d['time_s'], d['Ml_riser_kg'], color=COL[2])
    ax[2].set_ylabel('M_l no riser (kg)'); ax[2].set_xlabel('t (s)')
    for x in ax:
        x.axvline(340.81, color=COL[3], lw=0.8, ls='--')
    ax[0].annotate('primeira frente H7 (340,81 s)', (340.81, ax[0].get_ylim()[1]), xytext=(4, -10),
                   textcoords='offset points', fontsize=7, color='#333333')
    ax[0].set_title('T3C17 (OSC experimental): crescimento linear, primeiro bloqueio do gás e saturação (SS2 simulado)')
    save(fig, out, 'osc_T3C17_formation', 'r277/runs/C5_T3C17_OSC (0–300 s) + V5X_T3C17_OSC_600 (300–600 s), monitor.csv')


# ---------------------------------------------------------------------------------------------------- voidmap
def voidmap(out, run, t0=None, t1=None):
    rd = run if run.startswith('/') else f'{RES}/r278/runs/{run}'
    t, s, al = [], [], []
    with open(f'{rd}/fields.csv') as f:
        next(f)
        for line in f:
            v = line.split(',')
            tt = float(v[0])
            if t0 is not None and not (t0 <= tt <= t1):
                continue
            t.append(tt); s.append(float(v[1])); al.append(float(v[3]))
    t, s, al = np.array(t), np.array(s), np.array(al)
    ts = np.unique(t)
    ss = s[t == ts[0]]
    order = np.argsort(ss)
    A = np.full((len(ss), len(ts)), np.nan)
    for j, tt in enumerate(ts):
        m = t == tt
        if m.sum() == len(ss):
            A[:, j] = al[m][np.argsort(s[m])]
    fig, ax = plt.subplots(figsize=(10, 4))
    im = ax.pcolormesh(ts, ss[order], A, shading='nearest', cmap='Blues_r', vmin=0, vmax=1, rasterized=True)
    fig.colorbar(im, ax=ax, label='α (fração de vazio)')
    ax.set_xlabel('t (s)'); ax.set_ylabel('s (m) — oleoduto, depois riser')
    ax.set_title(f'{os.path.basename(rd)}: fração de vazio espaço-temporal')
    ax.grid(False)
    save(fig, out, f'void_spacetime_{os.path.basename(rd)}', f'{rd.replace(RES, "")}/fields.csv')


# ---------------------------------------------------------------------------------------------------- growth
def growth(out):
    fig, ax = plt.subplots(1, 2, figsize=(10, 3.8))
    pred = {'T3C17': (9.5406e-3, 23.858), 'T4C20': (-6.1402e-3, 24.556)}  # sigma_BE, T_BE (pre-registered)
    for j, c in enumerate(['T3C17', 'T4C20']):
        for i, e in enumerate(['1e-3', '1e-4']):
            rd = f'{RES}/r278/runs/P8_{c}_N51_e{e}'
            if not os.path.exists(f'{rd}/monitor.csv'):
                continue
            fj = f'{RES}/r278/osc/P8_{c}_N51_e{e}_fit_60_300.json'
            q = json.load(open(fj))
            d = cols(f'{rd}/monitor.csv', ['time_s', 'p_riser_base_Pa'])
            p = (d['p_riser_base_Pa'] - q['p_ref_Pa'] - q['offset_Pa']) / float(e)
            ax[j].plot(d['time_s'], p, color=COL[i], lw=0.7, label=f'ε = {e} (p_base − p_ref)/ε')
            if i == 0:
                tt = np.linspace(60, 300, 200)
                env = q['amplitude_at_t0_Pa'] / float(e) * np.exp(pred[c][0] * (tt - 60))
                ax[j].plot(tt, env, color=COL[3], ls='--', lw=1.0,
                           label=f'envoltória com σ_BE pré-registrado ({pred[c][0]:+.5f} 1/s)')
                ax[j].plot(tt, -env, color=COL[3], ls='--', lw=1.0)
                ax[j].text(0.02, 0.04, f"ajuste 60–300 s: σ = {q['sigma_fit_1_s']:+.5f} 1/s, T = {q['period_fit_s']:.3f} s",
                           transform=ax[j].transAxes, fontsize=7)
        ax[j].set_title(f'({"ab"[j]}) {c}: p na base do riser (BE, N51)')
        ax[j].set_xlabel('t (s)'); ax[j].set_ylabel('Pa por unidade de ε')
        ax[j].legend(fontsize=7, loc='upper left')
    save(fig, out, 'growth_decay_P8', 'r278/runs/P8_{T3C17,T4C20}_N51_e{1e-3,1e-4}/monitor.csv; ajustes r278/osc/*_fit_60_300.json')


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for p in sys.argv[2:]:
        k = p.split(':')
        if k[0] == 'voidmap':
            voidmap(out, k[1], *(float(x) for x in k[2:4])) if len(k) > 2 else voidmap(out, k[1])
        else:
            globals()[k[0]](out)


if __name__ == '__main__':
    main()
