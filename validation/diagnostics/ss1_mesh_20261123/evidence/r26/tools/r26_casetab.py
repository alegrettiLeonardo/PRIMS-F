#!/usr/bin/env python3
"""R26 P4/P5 case table: published case data (case_matrix.json), linear stability of the discrete steady state
(linmap/*.spec.json), nonlinear classification (map_class.json, frozen criteria) incl. LINEAR/GAS variants.
usage: r26_casetab.py ANALYSIS_DIR LINMAP_DIR OUT.json > table.md"""
import json, glob, os, sys, math
A, L, out = sys.argv[1:4]
m = json.load(open(os.path.join(A, 'case_matrix.json')))
cls = {r['run']: r for r in json.load(open(os.path.join(A, 'map_class.json')))['results']}
spec = {}
for f in glob.glob(os.path.join(L, '*.spec.json')):
    s = json.load(open(f)); spec[os.path.basename(f).split('.')[0]] = s
def lin(cid):
    s = spec.get('L_' + cid)
    if not s: return None
    for k in ('max_real', 'max_re', 'sigma_max', 'max_real_part'):
        if k in s: return s
    return s
rows = []
for r in m:
    cid = r['id'].replace('M26_', '')
    s = spec.get('L_' + cid, {})
    row = dict(id=cid, table=r['table'], type_exp=r.get('type_exp'), T_exp=r.get('T_exp_s'), T_bbn=r.get('T_bbn_s'),
               jl=r.get('jl'), jg=r.get('jg'), Ps=r.get('Ps_bar'), lin=s)
    for pre, key in (('M26_', 'base'), ('M26L_', 'linear'), ('M26G_', 'gas')):
        c = cls.get(pre + cid)
        if c: row[key] = {k: c.get(k) for k in ('category', 't_end_s', 'T_mean', 'A_mean', 'L_s_mean', 'x_max_m', 'reason', 'n_established_tail')}
    rows.append(row)
json.dump(rows, open(out, 'w'), indent=1, default=float)
print(sorted(set(k for s in spec.values() for k in s.keys()))[:40], file=sys.stderr)
for x in rows:
    b = x.get('base', {}); l = x.get('linear', {}); g = x.get('gas', {})
    print(x['id'], x['type_exp'], x['T_exp'], x['T_bbn'], x['jl'], x['jg'], x['Ps'], '|',
          {k: x['lin'].get(k) for k in list(x['lin'].keys())[:6]} if x['lin'] else None, '|', b.get('category'), b.get('t_end_s'),
          '| L', l.get('category'), l.get('t_end_s'), '| G', g.get('category'))
