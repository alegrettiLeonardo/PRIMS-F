#!/usr/bin/env python3
"""R26 linear-stability summary of the discrete steady states (Newton dt=inf + exact linearisation).
usage: r26_lintab.py LINMAP_DIR CASE_MATRIX.json OUT.json"""
import json, glob, os, sys
L, cm, out = sys.argv[1:4]
m = {r['id'].replace('M26_', ''): r for r in json.load(open(cm))}
res = {}
for f in sorted(glob.glob(os.path.join(L, 'L_*.spec.json'))):
    name = os.path.basename(f)[2:].split('.spec')[0]
    s = json.load(open(f)); v = list(s.values())[0] if len(s) == 1 and isinstance(list(s.values())[0], dict) else s
    row = dict(name=name, cells=v.get('cells'), steadiness=v.get('steadiness_max_scaled_L'), lag_vs_full=v.get('lag_vs_full_rel'))
    for J in ('JLAG', 'JFULL'):
        if J in v:
            j = v[J]; rm = j.get('rightmost', [{}])[0]
            row[J] = dict(n_unstable=j.get('n_unstable'), max_re=j.get('max_re_1_s'), period=rm.get('period_s'),
                          energy_riser=rm.get('energy_riser'))
    res[name] = row
json.dump(res, open(out, 'w'), indent=1)
keys = sorted(set(k for r in res.values() for k in r))
print('keys', keys)
stab = {'SF', 'PF', 'BF', 'SLUG', 'STABLE', 'ST'}
agree = {'T3': [0, 0], 'T4': [0, 0]}
for cid, r in m.items():
    x = res.get(cid)
    if not x: print(cid, 'NO STEADY STATE'); continue
    J = x.get('JFULL') or x.get('JLAG'); unst = (J['n_unstable'] or 0) > 0
    exp_unst = r['type_exp'] not in stab
    agree[r['table']][1] += 1; agree[r['table']][0] += (unst == exp_unst)
    print(f"{cid} exp {r['type_exp']:<4} jl {r['jl0']:<5} jg {r['jg0']:<5} P {r['Ps_bar_a']:<5} | "
          + ' | '.join(f"{k} n={x[k]['n_unstable']} re={x[k]['max_re']:+.3e} T={x[k]['period'] or 0:6.1f} Er={x[k]['energy_riser'] or 0:.3f}" for k in ('JLAG', 'JFULL') if k in x)
          + f" | Texp {r['T_exp_s']} Tbbn {r['T_bbn_s']}")
print('agreement (linear unstable <-> experimentally unstable):', agree)
g = {n: x for n, x in res.items() if n.startswith('G_')}
print('grid points', len(g), 'unstable', sum(1 for x in g.values() if ((x.get('JFULL') or x.get('JLAG'))['n_unstable'] or 0) > 0))
for n in sorted(g, key=lambda s: (float(s.split('_')[1][2:]), float(s.split('_')[2][2:]))):
    J = g[n].get('JFULL') or g[n].get('JLAG')
    print(n, J['n_unstable'], f"{J['max_re']:+.2e}", f"{J['period'] or 0:.1f}", end='; ')
print()
