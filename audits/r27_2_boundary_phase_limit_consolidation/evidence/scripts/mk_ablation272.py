#!/usr/bin/env python3
"""R27.2: ABLATION_MATRIX.csv from the run directories X_<case>_<config> (fixtures) and Y_* (evanescent-liquid options).
Reads run_status.txt, global_balance.csv, junction_transmission.csv, domain_events.csv; nothing from logs.
usage: mk_ablation272.py RUNS_DIR OUT_CSV"""
import sys, os, glob, csv, collections
CFG = {  # tag: (closure, outlet, junction, matrix id)
    'C000':   ('BBN LINEAR (R27 control)', 'REFUSE (legacy)', 'legacy', 'C000'),
    'C000V':  ('B1984 VBHERM DOWN (R27.1 V6)', 'REFUSE (legacy)', 'legacy', 'C000'),
    'C100S':  ('V6 + SHI_PROFILE', 'REFUSE (legacy)', 'legacy', 'C100'),
    'C100H':  ('SHI2005', 'REFUSE (legacy)', 'legacy', 'C100'),
    'C010L':  ('B1984 VBHERM DOWN (R27.1 V6)', 'LIQUID_RESERVOIR', 'legacy', 'C010'),
    'C110S':  ('V6 + SHI_PROFILE', 'GAS_RESERVOIR', 'legacy', 'C110'),
    'C110H':  ('SHI2005', 'GAS_RESERVOIR', 'legacy', 'C110'),
    'C110SL': ('V6 + SHI_PROFILE', 'LIQUID_RESERVOIR', 'legacy', 'C110'),
    'C110S_LQ': ('V6 + SHI_PROFILE + newton_liquid_update + liquid_flux_positivity', 'GAS_RESERVOIR', 'legacy', 'C110'),
}
FAM = {'T4C01': ('A', 'SS3'), 'T4C05': ('A', 'SS2'), 'T3C11': ('A', 'SS3'), 'T3C05': ('A', 'SS1'), 'T3C12': ('A', 'SS3'),
       'T3C06': ('A', 'SS3'), 'T3C08': ('A', 'SS3'), 'T3C04': ('B', 'SS1'), 'T4C09': ('B', 'SS1'), 'T4C06': ('B', 'SS2'),
       'T3C03': ('B', 'SS1')}
def kv(p):
    d = {}
    if os.path.exists(p):
        for ln in open(p, errors='replace'):
            if '=' in ln:
                k, v = ln.split('=', 1); d[k.strip()] = v.strip()
    return d
rows = []
for d in sorted(glob.glob(os.path.join(sys.argv[1], '[XY]_*'))):
    b = os.path.basename(d)
    if not os.path.isdir(d): continue
    st = kv(os.path.join(d, 'run_status.txt'))
    if 'status' not in st: continue
    p = b.split('_'); case = p[1]; tag = '_'.join(p[2:])
    if tag not in CFG: continue
    fam, reg = FAM.get(case, ('', ''))
    win = 30.0 if fam == 'A' else 20.0
    req = float(st.get('requested_time_s', 'nan')); reach = float(st['reached_time_s'])
    cl, ob, jn, mid = CFG[tag]
    r = dict(run=b, case=case, family=fam, exp_regime=reg, matrix_id=mid, config=tag, closure=cl, outlet=ob, junction=jn,
             control_factors='BRACKET+ACOUSTIC', start='declared REPLAY from the BBN state' if 'restart_closure_change' in st else 'same closure family (legacy)',
             window_s=win, status=st['status'], termination_reason=st.get('termination_reason', ''),
             advanced_s='%.4f' % (reach - (req - win)), completed=int(st['status'] == '0'),
             accepted_steps=st.get('accepted_steps', ''), rejected_steps=st.get('rejected_steps', ''),
             mass_balance_max_abs_liquid_kg=st.get('mass_balance_max_abs_liquid_kg', ''),
             mass_balance_max_abs_gas_kg=st.get('mass_balance_max_abs_gas_kg', ''))
    km = (st.get('outlet_kinematic_changed_mixture_pure', '') + ' ').split()
    r['outlet_kinematic_mixture'] = km[0] if km else ''
    r['outlet_kinematic_pure'] = km[1] if len(km) > 1 else ''
    li = lo = le = te = ge = go = 0.0
    gb = os.path.join(d, 'global_balance.csv')
    if os.path.exists(gb):
        with open(gb) as f:
            rd = csv.reader(f); h = [x.strip() for x in next(rd, [])]
            if 'Ml_out_kg' in h:
                idt, il, ig, ili = (h.index(k) for k in ('dt_s', 'Ml_out_kg', 'Mg_out_kg', 'Ml_in_kg'))
                for row in rd:
                    try: dt = float(row[idt]); ml = float(row[il]); mg = float(row[ig]); li += float(row[ili])
                    except (ValueError, IndexError): continue
                    if ml < 0: le -= ml; te += dt
                    else: lo += ml
                    if mg < 0: ge -= mg
                    else: go += mg
    r.update(liquid_in_inlet_kg='%.4f' % li, liquid_out_top_kg='%.4f' % lo, liquid_entering_top_kg='%.4f' % le,
             time_liquid_entering_top_s='%.3f' % te, gas_out_top_kg='%.5f' % go, gas_entering_top_kg='%.5f' % ge)
    n = nneg = 0; gmin = ''
    jt = os.path.join(d, 'junction_transmission.csv')
    if os.path.exists(jt):
        with open(jt) as f:
            rd = csv.reader(f); h = [x.strip() for x in next(rd, [])]
            if 'Gl_star_kg_m2_s' in h:
                ig = h.index('Gl_star_kg_m2_s')
                for row in rd:
                    try: g = float(row[ig])
                    except (ValueError, IndexError): continue
                    n += 1; nneg += g < 0; gmin = g if gmin == '' else min(gmin, g)
    r.update(junction_records=n, junction_liquid_reflux_records=nneg, min_Gl_star_kg_m2_s=('%.3f' % gmin if gmin != '' else ''))
    ev = collections.Counter()
    de = os.path.join(d, 'domain_events.csv')
    if os.path.exists(de):
        for row in csv.DictReader(open(de)):
            if (row.get('transition') or '').strip() == 'START': ev[(row.get('event') or '').strip()] += 1
    r['domain_event_starts'] = ';'.join('%s:%d' % kv_ for kv_ in sorted(ev.items()))
    rows.append(r)
# combinations that are not run, with the reason
NA = [('C010G', 'B1984 VBHERM DOWN (R27.1 V6)', 'GAS_RESERVOIR', 'legacy', 'C010', 'NOT_APPLICABLE',
       'a pure-gas external state needs a gas limit of the drift relation; refused at start (test RS_N5)'),
      ('C001/C101/C011/C111', 'any', 'any', 'new lambda2<=0 configuration', 'C001', 'NOT_APPLICABLE',
       'no new junction configuration implemented this round (JUNCTION_LAMBDA2_TRANSITION.md): H9 needs a pipe-side closure for gas entering the tracked liquid region and multiple pipe fronts')]
keys = list(rows[0]) if rows else []
with open(sys.argv[2], 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=keys + ['note']); w.writeheader()
    for r in rows: w.writerow(r)
    for tag, cl, ob, jn, mid, stt, note in NA:
        w.writerow(dict(run='-', case='all', matrix_id=mid, config=tag, closure=cl, outlet=ob, junction=jn, status=stt, note=note))
print(len(rows), 'runs')
t = collections.defaultdict(dict)
for r in rows:
    t[r['config']][r['case']] = ('OK' if r['status'] == '0' else r['status']) + '@%+.1f' % float(r['advanced_s'])
for c in CFG:
    if c in t:
        done = sum(1 for v in t[c].values() if v.startswith('OK'))
        le = sum(float(r['liquid_entering_top_kg']) for r in rows if r['config'] == c and r['status'] == '0')
        li = sum(float(r['liquid_in_inlet_kg']) for r in rows if r['config'] == c and r['status'] == '0')
        print('%-9s complete %d/%d | liquid entering top / inlet (completed) %.1f / %.1f kg | %s' % (c, done, len(t[c]), le, li, ' '.join('%s=%s' % kv_ for kv_ in sorted(t[c].items()))))
