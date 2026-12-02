#!/usr/bin/env python3
"""R27.6: figures of the stratified hyperbolicity / interfacial-stability analysis, from the TSV files written by
r276_stratified_hyperbolicity.py (real data only). usage: r276_plots.py DATA_DIR OUT_DIR"""
import sys
import os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt  # noqa: E402

DATA, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
C = ['#0072B2', '#D55E00', '#009E73', '#CC79A7']   # Okabe-Ito, fixed order
GRID = dict(color='#d0d0d0', lw=0.5)


def read(name):
    meta, rows, hdr = [], [], None
    for line in open(os.path.join(DATA, name)):
        if line.startswith('#'):
            meta.append(line[1:].strip())
            continue
        v = line.rstrip('\n').split('\t')
        if hdr is None:
            hdr = v
            continue
        rows.append(v)
    return meta, hdr, rows


def col(hdr, rows, key, conv=float):
    k = hdr.index(key)
    out = []
    for r in rows:
        try:
            out.append(conv(r[k]))
        except ValueError:
            out.append(float('nan'))
    return out


def first_nonhyp(meta):
    for m in meta:
        if m.startswith('FIRST_NON_HYPERBOLIC'):
            return float(m.split('p=')[1].split()[0])
    return None


def style(ax):
    ax.grid(True, **GRID)
    for s in ('top', 'right'):
        ax.spines[s].set_visible(False)


# 1. eigenvalues along the 1-wave integral curve: solver branches vs frozen branches (T3C11, accepted cell 53)
for case, target in (('T3C11', 2.89), ('T3C05', None)):
    fig, axs = plt.subplots(1, 2, figsize=(11, 4.2))
    for tag, ls, c, lab in (('old', '-', C[0], 'ramos do solver (Re comutado)'),
                            ('old_lock', '--', C[1], 'ramos congelados no estado inicial')):
        meta, hdr, rows = read('curve_%s_%s.tsv' % (case, tag))
        p = col(hdr, rows, 'p')
        axs[0].plot(p, col(hdr, rows, 'lam1'), ls, color=c, lw=1.6, label=lab)
        axs[0].plot(p, col(hdr, rows, 'lam3'), ls, color=c, lw=1.0)
        axs[1].plot(p, col(hdr, rows, 'lam2'), ls, color=c, lw=1.6, label=lab)
        pn = first_nonhyp(meta)
        if pn:
            for ax in axs:
                ax.axvline(pn, color=C[3], lw=1.2, ls=':')
            axs[0].annotate('1º estado não hiperbólico\np = %.4f' % pn, (pn, 0), xytext=(6, 10),
                            textcoords='offset points', fontsize=8, color='#333333')
    if target:
        axs[0].axvline(target, color='#666666', lw=1.0, ls='-.')
        axs[0].annotate('p_L* exigido pela junção (R27.5)', (target, 0), xytext=(-185, -120),
                        textcoords='offset points', fontsize=8, color='#333333')
    axs[0].set_title('%s — λ1 e λ3 ao longo da curva integral da família 1' % case, fontsize=10)
    axs[1].set_title('%s — λ2 (onda cinemática)' % case, fontsize=10)
    for ax in axs:
        ax.set_xlabel('p (adim., escala P_l0 = 101 325 Pa)')
        ax.set_ylabel('velocidade característica (adim., escala ω_u)')
        style(ax)
    axs[1].legend(fontsize=8, frameon=False)
    fig.tight_layout()
    fig.savefig(os.path.join(OUT, 'eigenvalues_along_1wave_%s.png' % case), dpi=130)
    plt.close(fig)

# 2. interfacial-stability margins along the curves (accepted cell 53), with the hyperbolicity loss
fig, axs = plt.subplots(1, 2, figsize=(11, 4.2), sharey=False)
for ax, case in zip(axs, ('T3C11', 'T3C05')):
    meta, hdr, rows = read('curve_%s_old_lock.tsv' % case)
    p = col(hdr, rows, 'p')
    ax.plot(p, col(hdr, rows, 'dinv'), '-', color=C[0], lw=1.6, label='IKH (B&T 1992 [12], sem termo viscoso)')
    ax.plot(p, col(hdr, rows, 'vkh'), '-', color=C[1], lw=1.6, label='VKH (B&T 1992 [12]–[14])')
    ax.axhline(0, color='#333333', lw=0.8)
    pn = first_nonhyp(read('curve_%s_old.tsv' % case)[0])
    if pn:
        ax.axvline(pn, color=C[3], lw=1.2, ls=':', label='perda de hiperbolicidade (ramos do solver)')
    xtd = col(hdr, rows, 'xtd')
    for x, pp in zip(xtd, p):
        if x >= 1:
            ax.axvline(pp, color=C[2], lw=1.2, ls='--', label='Taitel–Dukler [25]: X = 1')
            break
    ax.set_ylim(-0.4, 0.2)
    ax.set_title('%s — margens de estabilidade interfacial (m²/s²)' % case, fontsize=10)
    ax.set_xlabel('p (adim.)')
    style(ax)
axs[0].legend(fontsize=7.5, frameon=False, loc='lower left')
fig.tight_layout()
fig.savefig(os.path.join(OUT, 'stability_margins_along_1wave.png'), dpi=130)
plt.close(fig)

# 3. hyperbolicity / stability maps at fixed pressure, with the curve trajectories
for case, mapf, curves in (('T3C11', 'map_T3C11_p245.tsv', ('old', 'trial')),
                           ('T3C05', 'map_T3C05_p200.tsv', ('old', 'trial'))):
    meta, hdr, rows = read(mapf)
    a, ug, disc = col(hdr, rows, 'alpha'), col(hdr, rows, 'ug'), col(hdr, rows, 'disc')
    ikh = col(hdr, rows, 'dinv')
    groups = {0: [], 1: [], 2: []}
    for i in range(len(a)):
        k = 2 if not disc[i] > 0 else (1 if ikh[i] <= 0 else 0)
        groups[k].append((a[i], ug[i]))
    fig, ax = plt.subplots(figsize=(7.5, 5.2))
    labs = {0: 'hiperbólico, IKH estável', 1: 'hiperbólico, IKH instável (não estratificado)',
            2: 'não hiperbólico (Δ ≤ 0)'}
    cols = {0: C[0], 1: C[1], 2: C[3]}
    for k in (0, 1, 2):
        if groups[k]:
            xs, ys = zip(*groups[k])
            ax.scatter(xs, ys, s=9, color=cols[k], label=labs[k], edgecolors='none')
    for tag, mk in zip(curves, ('-', '--')):
        m2, h2, r2 = read('curve_%s_%s.tsv' % (case, tag))
        ax.plot(col(h2, r2, 'alpha'), col(h2, r2, 'ug'), mk, color='#222222', lw=1.4,
                label='curva integral família 1 (%s)' % ('célula aceita' if tag == 'old' else 'iterado de Newton'))
    ax.set_xlabel('α (fração de vazio)')
    ax.set_ylabel('u_g (adim.); u_l pela relação de fechamento R = 0')
    ax.set_title('%s — mapa a pressão fixa (%s)' % (case, meta[0].split('(')[0].replace('map at ', '')), fontsize=10)
    style(ax)
    ax.legend(fontsize=7.5, frameon=False, loc='lower left')
    fig.tight_layout()
    fig.savefig(os.path.join(OUT, 'hyperbolicity_map_%s.png' % case), dpi=130)
    plt.close(fig)

# 4. Hugoniot locus vs integral curve, and the Lax test
fig, axs = plt.subplots(1, 2, figsize=(11, 4.2))
for case, c in (('T3C05', C[0]), ('T3C11', C[1])):
    tag = 'old' if case == 'T3C05' else 'trial'
    m1, h1, r1 = read('curve_%s_%s.tsv' % (case, tag))
    m2, h2, r2 = read('hug_%s_%s.tsv' % (case, tag))
    axs[0].plot(col(h1, r1, 'p'), col(h1, r1, 'ug'), '-', color=c, lw=1.6, label='%s curva integral' % case)
    axs[0].plot(col(h2, r2, 'p'), col(h2, r2, 'ug'), '--', color=c, lw=1.2, label='%s Hugoniot' % case)
    lam0 = float([m for m in m2 if m.startswith('lambda(U0)')][0].split('=')[1].split()[0])
    ps, s = col(h2, r2, 'p'), col(h2, r2, 's')
    l1 = col(h2, r2, 'lam1', conv=lambda x: float(x) if 'j' not in x else float('nan'))
    axs[1].plot(ps, [x / abs(lam0) for x in s], '-', color=c, lw=1.6, label='%s  s/|λ1(U0)|' % case)
    axs[1].plot(ps, [x / abs(lam0) for x in l1], ':', color=c, lw=1.2, label='%s  λ1(U*)/|λ1(U0)|' % case)
axs[1].axhline(-1, color='#333333', lw=0.8)
axs[1].annotate('λ1(U0)', (axs[1].get_xlim()[0], -1), xytext=(4, 4), textcoords='offset points', fontsize=8)
axs[0].set_title('u_g do estado U* (adim.)', fontsize=10)
axs[1].set_title('Lax (1-choque) exige λ1(U*) < s < λ1(U0); aqui s > λ1(U0) em todo o ramo', fontsize=9)
for ax in axs:
    ax.set_xlabel('p* (adim.)')
    style(ax)
    ax.legend(fontsize=7.5, frameon=False)
fig.tight_layout()
fig.savefig(os.path.join(OUT, 'hugoniot_vs_integral_curve.png'), dpi=130)
plt.close(fig)
print('figures written to', OUT)
