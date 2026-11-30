#!/usr/bin/env python3
"""R27 P0.1: freeze R26_CATENARY_BASELINE.json — the 41 BBN-2010 cases of the R26 map as they were run and judged,
failed cases included. Sources (read-only): R26 evidence (case_matrix.json, nl_table.json, CRITERIA_R26.json), the R26
run directories (MANIFEST.json, run_status.txt, monitor.csv, steps.csv[.gz]) and decks.
usage: r27_baseline.py EVIDENCE_R26_DIR RES_DIR OUT.json"""
import json, sys, os, hashlib, gzip, csv, math, subprocess, ast
ev, res, out = sys.argv[1:4]
cm = {c['id'].replace('M26_', ''): c for c in json.load(open(f'{ev}/analysis/case_matrix.json'))}
nl = {c['case']: c for c in json.load(open(f'{ev}/analysis/nl_table.json'))}
crit = json.load(open(f'{ev}/criteria/CRITERIA_R26.json'))
def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''): h.update(b)
    return h.hexdigest()
def opn(p):
    if os.path.exists(p): return open(p)
    if os.path.exists(p + '.gz'): return gzip.open(p + '.gz', 'rt')
    return None
def status(d):
    s = {}
    try:
        for l in open(f'{d}/run_status.txt'):
            if '=' in l:
                k, v = l.split('=', 1); s[k.strip()] = v.strip()
    except FileNotFoundError: pass
    return s
def num(x):
    try: return float(x.split()[0])
    except Exception: return None
def mon_stats(d, t0frac=0.25, tmin=150.0):
    f = opn(f'{d}/monitor.csv')
    if f is None: return {}
    r = csv.reader(f); h = next(r); it = h.index('time_s'); ib = h.index('p_riser_base_Pa')
    t = []; p = []
    for row in r:
        try: t.append(float(row[it])); p.append(float(row[ib]))
        except Exception: pass
    if not t: return {}
    ts = max(tmin, t0frac * t[-1]); w = [pp for tt, pp in zip(t, p) if tt >= ts]
    if len(w) < 10: return {'t_last_s': t[-1], 'Pb_mean_bar': None, 'Pb_pp_bar': None, 'window_start_s': ts}
    return {'t_last_s': t[-1], 'window_start_s': ts, 'Pb_mean_bar': sum(w) / len(w) / 1e5, 'Pb_pp_bar': (max(w) - min(w)) / 1e5,
            'Pb_min_bar': min(w) / 1e5, 'Pb_max_bar': max(w) / 1e5}
def steps_last(d):
    f = opn(f'{d}/steps.csv')
    if f is None: return {}
    last = None; h = None
    for i, l in enumerate(f):
        if i == 0: h = l.strip().split(','); continue
        last = l
    if last is None: return {}
    v = dict(zip(h, last.strip().split(',')))
    return {k: num(v.get(k, '')) for k in ('step', 'cpu_total_s', 'wall_total_s', 'newton_iterations_total', 'rejected_steps_total')}
gf = subprocess.run(['gfortran', '--version'], capture_output=True, text=True).stdout.splitlines()[0]
cases = []
for case in sorted(cm, key=lambda c: (c[:2], int(c[3:]))):
    c = cm[case]; n = nl.get(case, {})
    rid = f'M26_{case}'; d = f'{res}/r26/runs/{rid}'; deck = f'{res}/r26/decks/{rid}.nml'
    e = {'case_id': case, 'table': c['table'], 'source': c['source'], 'run_id': rid,
         'bc': {'Ps_bar_a': c['Ps_bar_a'], 'T_C': c['T_C'], 'jg0_m_s': c['jg0'], 'jl0_m_s': c['jl0'], 'deck_overrides': c['overrides']},
         'experiment': {'regime': c['type_exp'], 'T_s': c['T_exp_s'], 'T_range_s': c['T_exp_range_s'], 'dP_bar': c['dP_exp_bar'],
                        'dP_is_max': c['dP_exp_is_max']},
         'bbn_model': {'T_s': c['T_bbn_s'], 'dP_bar': c['dP_bbn_bar'], 'x_max_m': c['x_max_bbn_m']}}
    if os.path.isdir(d):
        try: m = json.load(open(f'{d}/MANIFEST.json'))
        except Exception: m = {}
        g = m.get('git', {}); b = m.get('binary', {}); tc = m.get('toolchain', {}); sm = m.get('summary', {}); eff = m.get('effective', {})
        e['provenance'] = {'commit': g.get('sha'), 'branch': g.get('branch'), 'binary_path': b.get('path'), 'binary_sha256': b.get('sha256'),
                           'compiler_in_binary': tc.get('compiler_in_binary'), 'compiler_now': gf,
                           'build_flags': 'Makefile FFLAGS_RELEASE: -std=f2018 -Wall -Wextra -Wno-unused-parameter -Wno-unused-dummy-argument -fimplicit-none -ffree-line-length-none -fopenmp -Wa,--noexecstack -O2',
                           'deck_path': deck, 'deck_sha256': sha(deck) if os.path.exists(deck) else None,
                           'manifest_sha256': sha(f'{d}/MANIFEST.json') if os.path.exists(f'{d}/MANIFEST.json') else None, 'run_uid': m.get('run_uid')}
        keys = ['nodes', 'n_riser', 'time_dim', 'dt_max_s', 'dt_start_s', 'tol_res', 'closure_pipe', 'closure_riser', 'gas_eos', 'time_scheme',
                'spatial_reconstruction', 'junction_transmission', 'junction_seal', 'junction_front', 'riser_front', 'gas_flux_positivity',
                'dissipation_mode', 'newton_jacobian', 'separator_model', 'outlet_backflow', 'bendiksen_transition']
        def clean(v): return v.strip().strip('"').strip() if isinstance(v, str) else v
        e['configuration'] = {k: clean(sm.get(k, eff.get(k))) for k in keys if (k in sm or k in eff)}
        st = status(d)
        e['result_r26'] = {'status': st.get('status'), 'termination_reason': st.get('termination_reason'),
                           'reached_time_s': num(st.get('reached_time_s', '')), 'requested_time_s': num(st.get('requested_time_s', '')),
                           'last_rejection_status': st.get('last_rejection_status'),
                           'mass_balance_max_abs_liquid_kg': num(st.get('mass_balance_max_abs_liquid_kg', '')),
                           'mass_balance_max_abs_gas_kg': num(st.get('mass_balance_max_abs_gas_kg', '')),
                           'cpu_seconds': num(st.get('cpu_seconds', '')), 'wall_seconds': num(st.get('wall_seconds', '')),
                           'peak_rss_MB': None, 'peak_rss_note': 'not recorded in R26 (no RSS sampling); R27 runs record VmHWM via guard27'}
        e['result_r26'].update(steps_last(d))
        e['monitor_window'] = mon_stats(d, crit['criteria']['window_start_frac'], crit['criteria']['window_start_min_s'])
    e['classification_r26'] = {k: n.get(k) for k in ('category', 'T', 'A', 'L_s', 'x_max', 'n_est', 'family', 'linear_rerun',
                                                    'linear_rerun_family', 'linear_rerun_t_end', 'stability_agree', 'type_match',
                                                    'lin_n_unstable', 'lin_max_re')}
    cases.append(e)
doc = {'name': 'R26_CATENARY_BASELINE', 'frozen_utc': __import__('datetime').datetime.utcnow().isoformat() + 'Z',
       'description': 'R26 Catenary V1.0 qualification map, 41 cases of Balino, Burr & Nemoto (2010) Tables 3 and 4, exactly as run and '
                      'classified in round 26 (failed cases included). Immutable: later rounds compare against it, never edit it.',
       'r26_head': 'd8b8afceb91b4b028db9747aa9e57b930a6f5124', 'main_after_merge': 'df7f2015a73028da0077423994c1cc2d6bb34e72',
       'classifier': {'tool': 'r26_classify.py', 'criteria_sha256': crit['criteria_sha256'], 'classifier_source_sha256': crit['classifier_source_sha256'],
                      'criteria': crit['criteria'], 'frozen_utc': crit['frozen_utc']},
       'counts': {}, 'cases': cases}
from collections import Counter
doc['counts'] = {'cases': len(cases), 'category': dict(Counter(c['classification_r26']['category'] for c in cases)),
                 'family': dict(Counter(str(c['classification_r26']['family']) for c in cases))}
json.dump(doc, open(out, 'w'), indent=1)
print(json.dumps(doc['counts']))
print('sha256', sha(out))
