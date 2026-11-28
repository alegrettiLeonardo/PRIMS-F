#!/usr/bin/env python3
"""R26 P4.4/P5 nonlinear case table (markdown) from case_matrix.json, map_class.json (frozen classifier),
fail_causes.json (post-hoc attribution) and lin_summary.json. Post-hoc cause families (declared after the runs):
  A = Bendiksen regime transition Fr_j = 3.5 in the riser (STEP: boundary/cell recovery refused at Fr = 3.5; LINEAR:
      several riser cells inside the band) -> CONSTITUTIVE_LIMIT (attributed)
  B = seal formation at the junction with liquid falling back in the riser (T1 1623/3623 at the junction face)
      -> NUMERICAL_FAILURE (junction solver)
  C = other (no attribution)
usage: r26_nltab.py ANALYSIS_DIR OUT.md OUT.json"""
import json, math, os, sys
A, omd, oj = sys.argv[1:4]
M = json.load(open(os.path.join(A, 'case_matrix.json')))
C = {r['run']: r for r in json.load(open(os.path.join(A, 'map_class.json')))['results']}
FC = json.load(open(os.path.join(A, 'fail_causes.json'))) if os.path.exists(os.path.join(A, 'fail_causes.json')) else {}
LS = json.load(open(os.path.join(A, 'lin_summary.json')))
STABLE_EXP = {'SF', 'PF', 'BF', 'SLUG'}


def family(run):
    f = FC.get(run)
    if not f: return None
    s = f.get('snapshot', {}); lp = f.get('last_proposal', {})
    if s.get('n_Fr_band', 0) >= 1 and s.get('Fr_max', 0) >= 3.45: return 'A'
    if '3623' in (f.get('status', ''), f.get('last_rejection', ''), lp.get('status', '')) or (s.get('n_countercurrent_liquid', 0) >= 40 and s.get('alpha_first_riser', 1) < 0.2):
        return 'B'
    return 'C'


def fmt(x, n=2):
    return '—' if x is None or (isinstance(x, float) and math.isnan(x)) else f'{x:.{n}f}'.replace('.', ',')


rows, js = [], []
for r in M:
    cid = r['id'].replace('M26_', ''); base = C.get(r['id']); lin = C.get('M26L_' + cid)
    l = LS.get(cid, {}).get('JFULL', {})
    if base is None:
        cat = 'não executado'; fam = None
    else:
        cat = base['category']; fam = family(r['id']) if cat == 'NUMERICAL_FAILURE' else None
    lcat = lin['category'] if lin else None; lfam = family('M26L_' + cid) if lin and lcat == 'NUMERICAL_FAILURE' else None
    use = base if (base and base['category'] not in ('NUMERICAL_FAILURE', 'CONSTITUTIVE_LIMIT', 'INDETERMINATE')) else None
    exp_unst = r['type_exp'] not in STABLE_EXP
    if use:
        nl_unst = use['category'] not in ('STABLE',)
        agree = 'sim' if nl_unst == exp_unst and (use['category'] == r['type_exp'] or use['category'] in ('SS1', 'SS2', 'SS3', 'OSCILLATORY') and r['type_exp'] in ('SS1', 'SS2', 'SS3', 'OSC') or use['category'] == 'STABLE') else 'não'
        typ_match = use['category'].replace('OSCILLATORY', 'OSC') == r['type_exp'] or (use['category'] == 'STABLE' and not exp_unst)
    else:
        agree = None; typ_match = None
    texp = r['T_exp_s'] if r['T_exp_s'] else (f"{r['T_exp_range_s'][0]}–{r['T_exp_range_s'][1]}" if r.get('T_exp_range_s') else None)
    d = dict(case=cid, table=r['table'], type_exp=r['type_exp'], jg0=r['jg0'], jl0=r['jl0'], Ps=r['Ps_bar_a'], T_exp=texp, T_bbn=r['T_bbn_s'],
             dP_exp=r['dP_exp_bar'], dP_bbn=r['dP_bbn_bar'], lin_n_unstable=l.get('n_unstable'), lin_max_re=l.get('max_re'),
             category=cat, t_end=base.get('t_end_s') if base else None, T=base.get('T_mean') if base else None, A=base.get('A_mean') if base else None,
             L_s=base.get('L_s_mean') if base else None, x_max=base.get('x_max_m') if base else None, n_est=base.get('n_established_tail') if base else None,
             family=fam, linear_rerun=lcat, linear_rerun_family=lfam, linear_rerun_t_end=lin.get('t_end_s') if lin else None,
             stability_agree=(None if use is None else (('STABLE' == use['category']) == (not exp_unst))), type_match=typ_match)
    js.append(d)
json.dump(js, open(oj, 'w'), indent=1, default=float)
FAM = {'A': 'A: Fr_j = 3,5', 'B': 'B: selo/T1', 'C': 'C: outra'}
with open(omd, 'w') as f:
    f.write('| Caso | tipo exp. | j_g0 / j_l0 | T_exp / T_BBN (s) | Re λ (N51) | PRIMS-F (critério congelado) | t (s) | T (s) | ΔP_b (bar) | L_s (m) | causa (post hoc) | reexecução LINEAR |\n')
    f.write('|---|---|---|---|---|---|---|---|---|---|---|---|\n')
    for d in js:
        lr = '—' if d['linear_rerun'] is None else (d['linear_rerun'] + (f" ({FAM.get(d['linear_rerun_family'], '')}, {fmt(d['linear_rerun_t_end'], 1)} s)" if d['linear_rerun_family'] else ''))
        f.write(f"| {d['case']} | {d['type_exp']} | {fmt(d['jg0'], 3)} / {fmt(d['jl0'], 3)} | {d['T_exp'] or '—'} / {d['T_bbn'] or '—'} | "
                f"{fmt(d['lin_max_re'], 4)} | **{d['category']}** | {fmt(d['t_end'], 1)} | {fmt(d['T'])} | {fmt(d['A'], 3)} | {fmt(d['L_s'])} | "
                f"{FAM.get(d['family'], '—')} | {lr} |\n")
# summary counts
from collections import Counter
cnt = Counter(d['category'] for d in js); fams = Counter(d['family'] for d in js if d['family'])
est = [d for d in js if d['category'] in ('SS1', 'SS2', 'SS3', 'OSCILLATORY', 'STABLE')]
print('categories', dict(cnt)); print('families', dict(fams))
print('valid (non-failure) results', len(est), '; stability agreement', sum(1 for d in est if d['stability_agree']), 'of', len(est),
      '; type match', sum(1 for d in est if d['type_match']), 'of', len(est))
for d in est: print('  ', d['case'], d['type_exp'], '->', d['category'], 'T', fmt(d['T']), 'vs', d['T_exp'], '/', d['T_bbn'], 'A', fmt(d['A'], 3), 'vs', d['dP_exp'], '/', d['dP_bbn'])
