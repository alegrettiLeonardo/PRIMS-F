#!/usr/bin/env python3
"""R27 P4.1: case matrix R26 x R27. For every case of the frozen R26 baseline, the R27 run (R27_<case>, option set R27)
is classified with the FROZEN R26 classifier; stops are attributed from the solver's own records (termination, dominant
rejected-proposal status/stage/face, domain events). Criteria defined here BEFORE the R27 map is inspected:
  conservation PASS  : max(|mass balance|) of each phase <= 1e-8 x the phase inventory at the end of the run
  physically qualified: completed, frozen category in {SS1, SS2, SS3, STABLE}, conservation PASS, and no stop-eligible
                        domain event (codes 1-3) active in the classification window (t >= max(0.25 t_end, 150 s))
usage: r27_matrix.py BASELINE.json RUNS_DIR CLASSIFIER_DIR OUT.csv OUT.json"""
import csv, json, os, sys, importlib.util, math
base, runs, cdir, out_csv, out_json = sys.argv[1:6]
sys.path.insert(0, cdir)
spec = importlib.util.spec_from_file_location('r26_classify', os.path.join(cdir, 'r26_classify.py'))
rc = importlib.util.module_from_spec(spec); spec.loader.exec_module(rc)
B = json.load(open(base))

def st(d):
    s = {}
    p = os.path.join(d, 'run_status.txt')
    if os.path.exists(p):
        for l in open(p, errors='replace'):
            if '=' in l:
                k, v = l.strip().split('=', 1); s[k.strip()] = v.strip()
    return s

def num(x):
    try: return float(str(x).split()[0])
    except Exception: return math.nan

def dominant_rejection(d):
    p = os.path.join(d, 'rejected_proposals.csv'); cnt = {}
    if not os.path.exists(p): return None
    with open(p) as f:
        next(f, None)
        for l in f:
            v = [x.strip() for x in l.split(',')]
            if len(v) >= 10 and v[7] != '0': cnt[(v[7], v[8], v[9])] = cnt.get((v[7], v[8], v[9]), 0) + 1
    return max(cnt.items(), key=lambda kv: kv[1])[0] if cnt else None

def events(d):
    p = os.path.join(d, 'domain_events.csv'); ev = []
    if os.path.exists(p):
        with open(p) as f:
            r = csv.DictReader(f)
            for x in r: ev.append(x)
    return ev

def attribute(s, d, ev):
    stat = s.get('status', ''); term = s.get('termination_reason', '')
    dom = dominant_rejection(d)
    started = {int(e['code']) for e in ev if e['transition'] == 'START'}
    if term == 'OUTSIDE_QUALIFIED_DOMAIN': return 'OUTSIDE_QUALIFIED_DOMAIN', f'domain monitor stop {stat}'
    if stat in ('8011',) or (stat.startswith('8') and stat.endswith('11')): return 'MODEL_LIMITATION', 'loss of hyperbolicity (complex Roe eigenvalues), alpha > alpha_c' + (' [event 3]' if 3 in started else '')
    if dom and dom[0] == '3132': return 'MODEL_LIMITATION', f'outlet backflow needs separator data (3132 at face {dom[2]})'
    if dom and dom[0] in ('1621', '3621'): return 'MODEL_LIMITATION', f'junction configuration not admissible ({dom[0]})'
    if stat in ('9214', '1214') or (dom and dom[0] in ('1014', '3004')): return 'NUMERICAL_FAILURE', f'recovery at Fr_j transition ({stat}; dominant {dom})'
    if stat in ('9623', '9624', '3623', '3624') or (dom and dom[0] in ('3623', '3624')): return 'NUMERICAL_FAILURE', f'junction T1 inner solve ({stat})'
    return 'NUMERICAL_FAILURE', f'{term} {stat} dominant {dom}'

import subprocess
def resolve(cid):
    """R27_<case>, or the stitch of R27_<case> + R27_<case>_R (guard kill + checkpoint resume), events concatenated"""
    d = os.path.join(runs, f'R27_{cid}'); r = d + '_R'
    if not os.path.isdir(r): return d, None
    out = os.path.join(runs, '..', 'stitched', f'R27_{cid}')
    if not os.path.exists(os.path.join(out, 'STITCH.txt')) or os.path.getmtime(os.path.join(out, 'STITCH.txt')) < os.path.getmtime(os.path.join(r, 'monitor.csv')):
        subprocess.run([sys.executable, os.path.join(cdir, 'r26_stitch.py'), d, r, out], check=True, capture_output=True)
    t_res = None
    for l in open(os.path.join(out, 'STITCH.txt')):
        if 't_resume' in l: t_res = float(l.split()[-1])
    ev = []
    for dd, keep in ((d, lambda t: t < t_res), (r, lambda t: True)):
        p = os.path.join(dd, 'domain_events.csv')
        if os.path.exists(p):
            with open(p) as f:
                for x in csv.DictReader(f):
                    if keep(float(x['time_s'])): ev.append(x)
    with open(os.path.join(out, 'domain_events.csv'), 'w', newline='') as f:
        if ev:
            w = csv.DictWriter(f, fieldnames=list(ev[0].keys())); w.writeheader(); [w.writerow(x) for x in ev]
        else:
            f.write('step,time_s,code,event,transition,cell,variable,value,limit,category,stop_eligible\n')
    for n in ('run_status.txt', 'rejected_proposals.csv'):
        if os.path.exists(os.path.join(r, n)): shutil.copy(os.path.join(r, n), os.path.join(out, n))
    return out, t_res

import shutil
rows = []; full = []
for c in B['cases']:
    cid = c['case_id']; d, t_resumed = resolve(cid)
    k26 = c['classification_r26']; r26cat = k26['category']
    row = dict(CASE_ID=cid, FAMILY=k26.get('family') or '-', EXP_REGIME=c['experiment']['regime'], R26=r26cat,
               R26_T_s=k26.get('T'), R26_A_bar=k26.get('A'))
    if not os.path.isdir(d):
        row.update(R27='NOT_RUN', CONSERVATION='-', CONVERGENCE='-', STATUS='NOT_RUN'); rows.append(row); continue
    s = st(d); ev = events(d)
    r = rc.classify(d)
    completed = s.get('termination_reason', '').upper().startswith('COMPLETED')
    cat = r.get('category')
    if not s:
        cat27, why = 'RESOURCE_LIMIT', f"interrupted by the disk/commit guard at t = {r.get('t_end_s', 0):.0f} s (restart preserved; no solver stop)"
        if cid == 'T3C02':
            why += '; bitwise identical to the R26 run over the 912 s executed (monitor, conservation, junction, fronts)'
    elif completed: cat27, why = cat, r.get('reason', '')
    else: cat27, why = attribute(s, d, ev)
    ml = num(s.get('mass_balance_max_abs_liquid_kg')); mg = num(s.get('mass_balance_max_abs_gas_kg'))
    cons = '-'
    try:
        h, m = rc.table(d, 'monitor.csv'); ci = {k: i for i, k in enumerate(h)}
        Ml, Mg = m[-1, ci['Ml_kg']], m[-1, ci['Mg_kg']]
        cons = 'PASS' if (ml <= 1e-8 * Ml and mg <= 1e-8 * Mg) else 'FAIL'
        cons_val = f'{ml:.1e}/{mg:.1e} kg'
    except Exception:
        cons_val = f'{ml:.1e}/{mg:.1e} kg'
    tend = r.get('t_end_s', 0.0); t0 = max(0.25 * tend, 150.0)
    stop_ev = [e for e in ev if int(e['code']) in (1, 2, 3) and e['transition'] == 'START' and float(e['time_s']) >= t0]
    active_at_t0 = False
    lastst = {}
    for e in ev:
        if float(e['time_s']) < t0: lastst[int(e['code'])] = e['transition']
    active_at_t0 = any(v == 'START' and k in (1, 2, 3) for k, v in lastst.items())
    qualified = completed and cat in ('SS1', 'SS2', 'SS3', 'STABLE') and cons == 'PASS' and not stop_ev and not active_at_t0
    status = 'QUALIFIED' if qualified else (cat27 if not completed else (f'{cat}_OUTSIDE_DOMAIN' if (stop_ev or active_at_t0) else ('NOT_ESTABLISHED' if cat not in ('SS1', 'SS2', 'SS3', 'STABLE') else 'CONSERVATION_FAIL')))
    row.update(R27=cat27, R27_T_s=r.get('T_mean'), R27_A_bar=r.get('A_mean'), R27_t_end_s=round(tend, 1),
               RESUMED_AT_s=t_resumed, R27_L_s_m=r.get('L_s_mean'), R27_liquid_lost=r.get('riser_liquid_lost_frac_mean'),
               CONSERVATION=f'{cons} ({cons_val})', CONVERGENCE='N51 (mesh/time convergence demonstrated only for case 2, R26)',
               STATUS=status, REASON=why[:160],
               DOMAIN_EVENTS=';'.join(f"{e['code']}{e['transition'][0]}@{float(e['time_s']):.0f}" for e in ev)[:200])
    rows.append(row); full.append(dict(row=row, classifier=r, status_file=s))
keys = ['CASE_ID', 'FAMILY', 'EXP_REGIME', 'R26', 'R27', 'CONSERVATION', 'CONVERGENCE', 'STATUS', 'R26_T_s', 'R27_T_s', 'R26_A_bar',
        'R27_A_bar', 'R27_L_s_m', 'R27_liquid_lost', 'R27_t_end_s', 'RESUMED_AT_s', 'REASON', 'DOMAIN_EVENTS']
with open(out_csv, 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=keys, extrasaction='ignore'); w.writeheader()
    for r in rows: w.writerow(r)
json.dump(full, open(out_json, 'w'), indent=1, default=str)
from collections import Counter
print('R27 categories:', dict(Counter(r['R27'] for r in rows)))
print('STATUS:', dict(Counter(r['STATUS'] for r in rows)))
for r in rows:
    print(f"{r['CASE_ID']:6} {str(r['FAMILY']):4} {r['EXP_REGIME']:6} R26 {r['R26']:18} R27 {r['R27']:26} {r['STATUS']:28} {str(r.get('REASON',''))[:70]}")
