#!/usr/bin/env python3
"""R26 P5.4: pilot stability / regime map in (j_g0, j_l0), log axes as BBN 2010 Fig. 22.
Left: LINEAR stability of the discrete steady state (max Re lambda of J_FULL) on the 8x8 grid at Ps 2.013 bar a,
20 C, and at the Table 3 conditions; the Re = 0 boundary is drawn only between neighbouring grid points that both
have a valid spectrum. Right: NONLINEAR regime of the transient runs (frozen classifier) at the Table 3 points,
against the experimental type (Wordsworth et al. 1998 via BBN 2010 Table 3). Failures/indeterminate are shown as
such, never interpolated. usage: r26_map_fig.py ANALYSIS_DIR LINMAP_DIR OUT.png OUT.json"""
import glob, json, os, sys
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

A, L, PNG, OJ = sys.argv[1:5]
INK = '#52514e'
CAT = {'STABLE': ('#1baf8f', 'o'), 'SS1': ('#2a78d6', 's'), 'SS2': ('#4b3fb8', 'D'), 'SS3': ('#eb6834', '^'),
       'OSCILLATORY': ('#eda200', 'v'), 'INDETERMINATE': ('#9a9893', 'P'), 'CONSTITUTIVE_LIMIT': ('#c0392b', 'X'),
       'NUMERICAL_FAILURE': ('#000000', 'x')}
EXP = {'SS1': 's', 'SS2': 'D', 'SS3': '^', 'OSC': 'v', 'SF': 'o', 'PF': 'o', 'BF': 'o', 'SLUG': 'o'}
M = {r['id']: r for r in json.load(open(os.path.join(A, 'case_matrix.json')))}
lin = {}
for f in glob.glob(os.path.join(L, '*.spec.json')):
    k = os.path.basename(f)[:-10]
    try:
        d = list(json.load(open(f)).values())[0]
        lin[k] = dict(max_re=d['JFULL']['max_re_1_s'], n_unst=d['JFULL']['n_unstable'],
                      period=(d['JFULL']['rightmost'][0]['period_s'] if d['JFULL']['rightmost'] else None),
                      steadiness=d['steadiness_max_scaled_L'])
    except Exception as e:  # noqa
        lin[k] = dict(error=repr(e))
pts = [l.split() for l in open(os.path.join(L, 'points.txt'))]
cls = {}
if os.path.exists(os.path.join(A, 'map_class.json')):
    for r in json.load(open(os.path.join(A, 'map_class.json')))['results']:
        cls[r['run']] = r
fig, (a1, a2) = plt.subplots(1, 2, figsize=(10.5, 6.0), sharey=True)
# --- left: linear
gr = [(float(p[3]), float(p[4]), lin.get(p[0], {})) for p in pts if p[0].startswith('L_G_')]
for jg, jl, s in gr:
    if 'max_re' in s:
        c = '#c0392b' if s['max_re'] > 0 else '#1baf8f'
        a1.scatter(jg, jl, s=46, marker='o' if s['max_re'] <= 0 else 's', facecolor=c, edgecolor='white', linewidth=1.5, zorder=3)
    else:
        a1.scatter(jg, jl, s=40, marker='x', color='#000000', zorder=3)
jgs = sorted({g for g, _, _ in gr}); jls = sorted({l for _, l, _ in gr})
V = np.full((len(jls), len(jgs)), np.nan)
for jg, jl, s in gr:
    if 'max_re' in s: V[jls.index(jl), jgs.index(jg)] = s['max_re']
if np.isfinite(V).sum() > 4:
    X, Y = np.meshgrid(np.log10(jgs), np.log10(jls))
    cs = a1.contour(10 ** X, 10 ** Y, np.where(np.isfinite(V), np.sign(V) * np.log10(1 + np.abs(V) * 1e4), np.nan), levels=[0], colors=[INK], linewidths=1.2)
for p in pts:
    if p[0].startswith('L_T3'):
        s = lin.get(p[0], {})
        if 'max_re' in s:
            a1.scatter(float(p[3]), float(p[4]), s=22, marker='+', color='#2a78d6' if s['max_re'] > 0 else '#1baf8f', zorder=4)
a1.scatter([], [], s=46, marker='s', facecolor='#c0392b', edgecolor='white', label='grade: instável (Re λ > 0)')
a1.scatter([], [], s=46, marker='o', facecolor='#1baf8f', edgecolor='white', label='grade: estável')
a1.scatter([], [], s=40, marker='x', color='#000000', label='grade: sem estacionário')
a1.scatter([], [], s=22, marker='+', color='#2a78d6', label='Tabela 3: instável')
a1.scatter([], [], s=22, marker='+', color='#1baf8f', label='Tabela 3: estável')
a1.plot([], [], color=INK, lw=1.2, label='Re λ = 0 (entre vizinhos válidos)')
a1.legend(frameon=False, fontsize=6.5, loc='upper center', bbox_to_anchor=(0.5, -0.16), ncol=2)
a1.set_title('Estabilidade linear do estacionário discreto\n(Ps 2,013 bar a, 20 °C, N51, J exato)', fontsize=9, color=INK)
# --- right: nonlinear vs experiment
for cid, r in M.items():
    if r['table'] != 'T3': continue
    x, y = r['jg0'], r['jl0']
    a2.scatter(x, y, s=90, marker=EXP.get(r['type_exp'], 'o'), facecolor='none', edgecolor=INK, linewidth=1.0, zorder=2)
    c = cls.get(cid)
    if c is None and os.path.isdir(os.path.join(A, '..', 'runs', cid)):
        c = dict(category='INDETERMINATE')        # started but stopped by the operator (cost): never a regime
    cl = cls.get(cid.replace('M26_', 'M26L_'))
    if cl and c and c['category'] == 'NUMERICAL_FAILURE':
        # base (STEP) run stopped at the Fr_j = 3.5 gap and was rerun with bendiksen_transition='LINEAR' (rule-based
        # requeue, declared post hoc): show the LINEAR result, tagged 'L'
        c = cl
        a2.annotate('L', (x, y), xytext=(5, 4), textcoords='offset points', fontsize=6.5, color=INK)
    if c:
        col, mk = CAT.get(c['category'], ('#9a9893', 'P'))
        a2.scatter(x, y, s=34, marker=mk, color=col, zorder=3)
    a2.annotate(cid.replace('M26_T3C', ''), (x, y), xytext=(-9, -9), textcoords='offset points', fontsize=5.5, color='#9a9893')
for k, (col, mk) in CAT.items():
    a2.scatter([], [], marker=mk, color=col, label=k)
a2.scatter([], [], marker='s', facecolor='none', edgecolor=INK, label='experimento (contorno: SS1 □, SS3 △, OSC ▽, estável ○)')
a2.scatter([], [], marker='$L$', color=INK, label="L: reexecução bendiksen_transition='LINEAR'")
a2.legend(frameon=False, fontsize=6.5, loc='upper center', bbox_to_anchor=(0.5, -0.16), ncol=2)
a2.set_title('Regime não linear PRIMS-F (cheio) vs experimento (contorno)\nBBN 2010 Tabela 3', fontsize=9, color=INK)
for a in (a1, a2):
    a.set_xscale('log'); a.set_yscale('log'); a.set_xlim(0.01, 10); a.set_ylim(0.01, 10)
    a.set_xlabel('j_g0 (m/s, padrão)'); a.grid(True, which='major', color='#e6e4df', lw=0.6)
    for sp in ('top', 'right'): a.spines[sp].set_visible(False)
a1.set_ylabel('j_l0 (m/s)')
fig.tight_layout(); fig.savefig(PNG, dpi=160)
json.dump(dict(linear=lin, classes={k: v.get('category') for k, v in cls.items()}), open(OJ, 'w'), indent=1)
print('linear points', len([1 for s in lin.values() if 'max_re' in s]), 'classified runs', len(cls))
