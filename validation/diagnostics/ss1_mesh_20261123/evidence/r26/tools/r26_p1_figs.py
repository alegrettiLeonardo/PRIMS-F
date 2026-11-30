#!/usr/bin/env python3
"""R26 P1 figures from recovery_maps.json and c3_limit.json. usage: r26_p1_figs.py P1DIR FIGDIR"""
import json, math, os, sys
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

P, F = sys.argv[1], sys.argv[2]; os.makedirs(F, exist_ok=True)
C = ['#2a78d6', '#eb6834', '#1baf8f', '#eda200', '#4b3fb8']; INK = '#52514e'
plt.rcParams.update({'font.size': 9, 'axes.edgecolor': INK, 'axes.labelcolor': INK, 'xtick.color': INK, 'ytick.color': INK,
                     'axes.spines.top': False, 'axes.spines.right': False, 'lines.linewidth': 1.6})
R = json.load(open(P + '/maps/recovery_maps.json')); L = json.load(open(P + '/c3_limit.json'))


def slog(x):            # signed log10 coordinate for j_l (|j_l| >= 1e-22 shown)
    return np.sign(x) * (np.log10(np.maximum(np.abs(x), 1e-22)) + 22)


# 1. U3(j_l) at the fixture (inclined, 16.85 deg) for the three closures
fig, ax = plt.subplots(figsize=(6.4, 3.6))
for k, (key, lab) in enumerate([('fixture_CHEXAL_PAPER', 'Chexal publicado (contracorrente inclinada recusada)'),
                               ('fixture_CHEXAL_PCLV', 'continuação EPRI-PCLV (não publicada)'),
                               ('fixture_BENDIKSEN', 'Bendiksen (BBN 2010)')]):
    cur = np.array(sorted(R[key]['curve']))
    m = np.abs(cur[:, 0]) <= 0.05
    ax.plot(slog(cur[m, 0]), cur[m, 2], 'o-' if k < 2 else '-', ms=2.5, color=C[k], label=lab, zorder=3 - k)
ax.axhspan(0.838, 0.954, color=C[1], alpha=0.12, lw=0)
ax.text(-21, 0.96, 'faixa com 3 raízes (PCLV)', color=INK, fontsize=8)
ax.annotate('salto em j_l = 0', xy=(0, 0.84), xytext=(3, 0.70), fontsize=8, color=INK, arrowprops=dict(arrowstyle='-', color=INK, lw=0.8))
ax.set_xticks([-20, -10, -4, 0, 4, 10, 20])          # position p <-> |j_l| = 10^(|p| - 22)
ax.set_xticklabels(['-1e-2', '-1e-12', '-1e-18', '0', '1e-18', '1e-12', '1e-2'])
ax.set_xlabel('j_l (m/s), escala log simétrica'); ax.set_ylabel('U₃ = ρ_l j_l + ρ_g j_g (kg m⁻² s⁻¹)')
ax.set_ylim(0.5, 1.4); ax.legend(frameon=False, fontsize=7.5, loc='upper left')
ax.set_title('Recuperação conservativa no estado 1071 (α = 0,4296; 16,85° da vertical)', fontsize=9, color=INK)
fig.tight_layout(); fig.savefig(F + '/p1_recovery_fixture_1071.png', dpi=160); plt.close(fig)

# 2. published countercurrent C3 vs |Re_f|
fig, ax = plt.subplots(figsize=(6.0, 3.2))
xs = []; ys = []
for r in L['c3_down']:
    v = r['Re_f']; x = float(str(v).replace('1e', '')) if isinstance(v, str) else math.log10(v)
    xs.append(x); ys.append(float(r['C3']))
ax.plot(xs, ys, 'o-', color=C[0], ms=3, label='C₃ contracorrente, Eqs. 3-35/3-36 (j_l < 0)')
ax.axhline(2.0, color=C[1], lw=1.2, ls='--', label='C₃ cocorrente em j_l = 0 (Eq. 3-34)')
ax.set_xlabel('log₁₀ |Re_f|'); ax.set_ylabel('C₃'); ax.legend(frameon=False, fontsize=7.5)
ax.axvspan(-1100, -308, color='#999999', alpha=0.15, lw=0); ax.text(-1050, 1.15, 'abaixo do binary64', fontsize=7.5, color=INK)
ax.set_title('Chexal (1992): continuidade em j_l = 0 só com ordem |Re_f|^0,001', fontsize=9, color=INK)
fig.tight_layout(); fig.savefig(F + '/p1_chexal_c3_limit.png', dpi=160); plt.close(fig)

# 3. Bendiksen: alpha_c and the no-root band per unit alpha vs theta; H(j) STEP vs LINEAR
B = R['bendiksen_analytic']
th = [b['theta_from_horizontal_deg'] for b in B]
fig, (a1, a2) = plt.subplots(1, 2, figsize=(7.4, 3.2))
a1.plot(th, [b['alpha_c_low'] for b in B], color=C[0], label='α_c, Fr < 3,5')
a1.plot(th, [b['alpha_c_high'] for b in B], color=C[1], label='α_c, Fr > 3,5')
a1.set_xlabel('θ (graus da horizontal)'); a1.set_ylabel('α_c = ρ_l/[(ρ_l − ρ_g) C₀]'); a1.legend(frameon=False, fontsize=7.5)
a1.set_title('Singularidade da recuperação', fontsize=9, color=INK)
g, D, rl, rg, al, t = 9.81, 0.05254, 997.1, 1.88, 0.5, math.radians(60)
v = math.sqrt(g * D); js = np.linspace(3.4, 3.6, 801) * v
def coef(j, lin):
    fr = abs(j) / v; cl, ul = 1.05 + 0.15 * math.sin(t), v * (0.35 * math.sin(t) + 0.54 * math.cos(t)); ch, uh = 1.2, 0.35 * v * math.sin(t)
    if lin and 3.495 < fr < 3.505:
        w = (fr - 3.495) / 0.01; return (1 - w) * cl + w * ch, (1 - w) * ul + w * uh
    return (cl, ul) if fr < 3.5 else (ch, uh)
for k, lin in enumerate((False, True)):
    H = [rl * j - al * (rl - rg) * (coef(j, lin)[0] * j + coef(j, lin)[1]) for j in js]
    a2.plot(js / v, H, color=C[k], lw=1.4 if lin else 2.2, label='LINEAR (código original)' if lin else 'STEP (BBN 2010 impresso)')
a2.set_xlabel('Fr_j = j/√(gD)'); a2.set_ylabel('H(j) + U₃ (kg m⁻² s⁻¹)'); a2.legend(frameon=False, fontsize=7.5)
a2.set_title('H(j) em α = 0,5, θ = 60°', fontsize=9, color=INK)
fig.tight_layout(); fig.savefig(F + '/p1_bendiksen_domain.png', dpi=160); plt.close(fig)

# 4. relative width of the multi-root band vs theta and alpha
M = R['chexal_map']; ths = sorted({r['theta_from_vertical_deg'] for r in M}); als = sorted({r['alpha'] for r in M})
fig, ax = plt.subplots(figsize=(6.0, 3.2))
for k, thv in enumerate([0.0, 16.85, 45.0, 75.0]):
    rows = [r for r in M if r['theta_from_vertical_deg'] == thv]
    w = [r['CHEXAL_PCLV']['multi_root_width'] / r['CHEXAL_PAPER']['U3_reversal'] for r in rows]
    ax.plot([r['alpha'] for r in rows], w, 'o-', ms=3, color=C[k], label=f'{thv:g}° da vertical' + (' (publicado = PCLV)' if thv == 0 else ' (PCLV)'))
ax.set_xlabel('α'); ax.set_ylabel('largura da faixa de 3 raízes / U₃(reversão)'); ax.legend(frameon=False, fontsize=7.5)
ax.set_title('Chexal: faixa de recuperação múltipla junto à reversão do líquido', fontsize=9, color=INK)
fig.tight_layout(); fig.savefig(F + '/p1_chexal_multiroot_band.png', dpi=160); plt.close(fig)
print('figures written to', F)
