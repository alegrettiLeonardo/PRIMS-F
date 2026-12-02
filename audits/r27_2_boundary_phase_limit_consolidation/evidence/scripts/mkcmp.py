#!/usr/bin/env python3
"""R27.2: R26_R27_R271_R272_COMPARISON.csv (per case) and R26_TOP_BOUNDARY_ANNOTATION.csv (read-only use of R26/R27/R27.1).
usage: mkcmp.py AUDIT_DIR R272_RESULTS_DIR"""
import csv, sys, os, json
A, Q = sys.argv[1], sys.argv[2]
W = os.path.dirname(os.path.dirname(A))
m27 = {r['CASE_ID']: r for r in csv.DictReader(open(os.path.join(W, 'audits/r27_catenary_qualification/R27_CASE_MATRIX.csv')))}
ab271 = {}
for r in csv.DictReader(open(os.path.join(W, 'audits/r27_1_mathematical_consolidation/CLOSURE_ABLATION.csv'))):
    if r['matrix'] == 'closure_ablation':
        ab271[(r['case'], r['config'])] = ('OK' if r['status'] == '0' else r['status']) + '@%+.1fs' % float(r['advanced_s'])
ab272 = {}
for r in csv.DictReader(open(os.path.join(A, 'ABLATION_MATRIX.csv'))):
    if r['run'] != '-':
        ab272[(r['case'], r['config'])] = ('OK' if r['status'] == '0' else r['status']) + '@%+.1fs' % float(r['advanced_s'])
cls = {}
p = os.path.join(Q, 'p5/classify_all.txt')
if os.path.exists(p):
    for ln in open(p):
        x = ln.split()
        if len(x) >= 2 and x[0].startswith('Z_'): cls[x[0]] = ln.strip()
led = {}
p = os.path.join(W, 'audits/r27_1_mathematical_consolidation/evidence/top/r26_baseline_outlet_ledger.csv')
for r in csv.DictReader(open(p)): led[r['run']] = r
cases = ['T3C02', 'T3C03', 'T3C04', 'T3C05', 'T4C09', 'T4C03', 'T4C05', 'T4C06', 'T3C06', 'T3C08', 'T3C11', 'T3C12', 'T4C01']
rows = []
for c in cases:
    m = m27.get(c, {})
    z = [v for k, v in cls.items() if k.startswith('Z_' + c + '_')]
    rows.append(dict(case=c, exp_regime=m.get('EXP_REGIME', ''), R26=m.get('R26', ''), R27=m.get('R27', ''),
                     R271_R27set=ab271.get((c, 'R27'), ''), R271_V6=ab271.get((c, 'V6'), ''),
                     R272_C000_R27set=ab272.get((c, 'C000'), ''), R272_C000V_V6=ab272.get((c, 'C000V'), ''),
                     R272_C100S_gaslimit_legacyBC=ab272.get((c, 'C100S'), ''), R272_C110SL_gaslimit_liquidres=ab272.get((c, 'C110SL'), ''),
                     R272_C110S_gaslimit_gasres=ab272.get((c, 'C110S'), ''), R272_C110H_SHI2005_gasres=ab272.get((c, 'C110H'), ''),
                     R272_from_t0=' | '.join(z)))
with open(os.path.join(A, 'R26_R27_R271_R272_COMPARISON.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
ann = []
for run in ('M26_T4C16', 'M26_T4C03', 'M26_T4C07_R', 'M26_T3C15', 'M26_T3C18'):
    r = led[run]; c = run.split('_')[1]; m = m27.get(c, {})
    ann.append(dict(run=run, case=c, exp_regime=m.get('EXP_REGIME', ''), R26_class=m.get('R26', ''),
                    liquid_entering_top_kg='%.2f' % float(r['liquid_entering_top_kg']),
                    entering_over_outflow='%.3f' % float(r['entering_over_outflow']),
                    fraction_of_time_entering='%.3f' % float(r['fraction_of_time_entering']),
                    classification='TOP_BOUNDARY_NOT_QUALIFIED',
                    note='R26 baseline unchanged; completed with liquid entering through the outlet without a separator datum'))
with open(os.path.join(A, 'R26_TOP_BOUNDARY_ANNOTATION.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(ann[0])); w.writeheader(); w.writerows(ann)
for a in ann: print(a['run'], a['exp_regime'], a['R26_class'], a['liquid_entering_top_kg'], a['entering_over_outflow'])
print(len(rows), 'comparison rows')
