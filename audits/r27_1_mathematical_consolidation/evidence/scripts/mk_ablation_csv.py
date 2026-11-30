#!/usr/bin/env python3
"""R27.1: assemble CLOSURE_ABLATION.csv from the run directories (AB_* closure/option ablation, TB_* top boundary).
Usage: mk_ablation_csv.py RUNS_DIR OUT_CSV.  Reads only run_status.txt, closure_contract.txt, junction_transmission.csv,
domain_events.csv of each run; nothing is inferred from logs."""
import sys, os, glob, csv
CFG = {'R27': 'BBN LINEAR + BRACKET + ACOUSTIC (R27 set)', 'A00': 'BBN LINEAR + RESIDUAL + FLUX (R26 control)',
       'A10': 'BBN LINEAR + RESIDUAL + ACOUSTIC', 'A01': 'BBN LINEAR + BRACKET + FLUX',
       'V1': 'BBN SMOOTH + BRACKET + ACOUSTIC', 'V1R': 'BBN SMOOTH + RESIDUAL + ACOUSTIC',
       'V2': 'BBN_SIN2 SMOOTH + BRACKET + ACOUSTIC', 'V3': 'B1984 SMOOTH + BRACKET + ACOUSTIC',
       'V4': 'B1984 SMOOTH + downflow B1984 + BRACKET + ACOUSTIC', 'V5': 'B1984 VBHERM + BRACKET + ACOUSTIC', 'V6': 'B1984 VBHERM + downflow B1984 + BRACKET + ACOUSTIC'}
FAM = {'T4C01': 'A', 'T4C05': 'A', 'T3C11': 'A', 'T3C05': 'A', 'T3C12': 'A', 'T3C06': 'A', 'T3C08': 'A',
       'T3C04': 'B', 'T4C09': 'B', 'T4C06': 'B', 'T3C03': 'B'}
def kv(p):
    d = {}
    if os.path.exists(p):
        for ln in open(p, errors='replace'):
            if '=' in ln:
                k, v = ln.split('=', 1); d[k.strip()] = v.strip()
    return d
rows = []
for d in sorted(glob.glob(os.path.join(sys.argv[1], '*'))):
    b = os.path.basename(d)
    if not os.path.isdir(d) or not (b.startswith('AB_') or b.startswith('TB_')): continue
    st = kv(os.path.join(d, 'run_status.txt'))
    if 'status' not in st: continue
    p = b.split('_'); case, tag = p[1], p[2]
    r = dict(run=b, matrix=('closure_ablation' if p[0] == 'AB' else 'top_boundary_reservoir'), case=case, family=FAM.get(case, ''),
             config=tag, options=CFG.get(tag, ''), outlet_backflow='REFUSE', outlet_reservoir_alpha='')
    if p[0] == 'TB': r.update(outlet_backflow='RESERVOIR', outlet_reservoir_alpha='0.' + p[3][2:])
    reach = float(st['reached_time_s']); req = float(st.get('requested_time_s', 'nan'))
    win = 30.0 if r['family'] == 'A' else 20.0
    r.update(t_restart_s='%.5f' % (req - win), window_s=win, status=st['status'], termination_reason=st.get('termination_reason', ''),
             reached_time_s='%.5f' % reach, advanced_s='%.5f' % (reach - (req - win)), completed_window=int(st['status'] == '0'),
             last_rejection_status=st.get('last_rejection_status', ''), accepted_steps=st.get('accepted_steps', ''),
             rejected_steps=st.get('rejected_steps', ''))
    ev = (st.get('domain_event_active_steps', '') .split() + [''] * 5)[:5]
    r.update(steps_fr_transition_event1=ev[0], steps_outlet_reversal_event2=ev[1], steps_alpha_critical_event3=ev[2],
             steps_junction_reflux_margin_event4=ev[3], steps_riser_countercurrent_event5=ev[4],
             seal_events_cumulative=st.get('seal_events', ''), unseal_events_cumulative=st.get('unseal_events', ''),
             outlet_reservoir_evaluations=st.get('outlet_reservoir_evaluations', ''),
             mass_balance_max_abs_liquid_kg=st.get('mass_balance_max_abs_liquid_kg', ''),
             mass_balance_max_abs_gas_kg=st.get('mass_balance_max_abs_gas_kg', ''))
    gmin = ''; nneg = n = 0; cfgs = set()
    jt = os.path.join(d, 'junction_transmission.csv')
    if os.path.exists(jt):
        with open(jt) as f:
            rd = csv.reader(f); h = [x.strip() for x in next(rd, [])]
            if 'Gl_star_kg_m2_s' in h:
                ig = h.index('Gl_star_kg_m2_s'); ic = h.index('configuration')
                for row in rd:
                    try: g = float(row[ig]); c = int(float(row[ic]))
                    except (ValueError, IndexError): continue
                    n += 1; nneg += g < 0; gmin = g if gmin == '' else min(gmin, g); cfgs.add(c)
    r.update(junction_records=n, junction_records_liquid_reflux=nneg, min_Gl_star_kg_m2_s=('%.4f' % gmin if gmin != '' else ''),
             junction_configurations=' '.join(str(c) for c in sorted(cfgs)))
    amax = ''
    de = os.path.join(d, 'domain_events.csv')
    if os.path.exists(de):
        with open(de) as f:
            rd = csv.DictReader(f)
            for row in rd:
                if (row.get('event') or '').strip() == 'ALPHA_CRITICAL' and (row.get('transition') or '').strip() == 'START':
                    try: amax = '%.5f/%.5f' % (float(row['value']), float(row['limit']))
                    except (ValueError, KeyError): pass
    r['first_alpha_critical_alpha_over_limit'] = amax
    # outlet ledger of the window (global_balance.csv): liquid that ENTERS through the top boundary
    li = lneg = tneg = lout = 0.0; gneg = 0.0
    gb = os.path.join(d, 'global_balance.csv')
    if os.path.exists(gb):
        with open(gb) as f:
            rd = csv.reader(f); h = [x.strip() for x in next(rd, [])]
            if 'Ml_out_kg' in h:
                idt, il, ig, ili = (h.index(k) for k in ('dt_s', 'Ml_out_kg', 'Mg_out_kg', 'Ml_in_kg'))
                for row in rd:
                    try: dt = float(row[idt]); ml = float(row[il]); mg = float(row[ig]); li += float(row[ili])
                    except (ValueError, IndexError): continue
                    if ml < 0: lneg -= ml; tneg += dt
                    else: lout += ml
                    if mg < 0: gneg -= mg
    r.update(liquid_in_inlet_kg='%.4f' % li, liquid_out_top_kg='%.4f' % lout, liquid_entering_top_kg='%.4f' % lneg,
             time_liquid_entering_top_s='%.3f' % tneg, gas_entering_top_kg='%.3e' % gneg)
    rows.append(r)
with open(sys.argv[2], 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
print(len(rows), 'rows')
import collections
t = collections.defaultdict(dict)
for r in rows:
    key = r['config'] + (('/R' + r['outlet_reservoir_alpha']) if r['matrix'].startswith('top') else '')
    t[r['case']][key] = ('OK' if r['status'] == '0' else r['status']) + '@%+.1f' % float(r['advanced_s'])
for c in t: print(c, ' '.join('%s=%s' % kv for kv in sorted(t[c].items())))
