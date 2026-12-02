#!/usr/bin/env python3
"""R27.1 P5: outlet ledger of every R26 baseline run (READ ONLY): liquid that enters the domain through the top boundary.
usage: r26_ledger.py R26_RUNS_DIR BASELINE_JSON OUT_CSV"""
import sys, os, gzip, csv, glob, json
runs, bj, out = sys.argv[1:4]
base = {}
try:
    j = json.load(open(bj))
    cases = j.get('cases', j) if isinstance(j, dict) else j
    it = cases.items() if isinstance(cases, dict) else ((c.get('case') or c.get('id'), c) for c in cases)
    for k, v in it:
        if isinstance(v, dict): base[str(k)] = v
except Exception as e:
    print('baseline json not parsed:', e)
def op(p):
    return gzip.open(p + '.gz', 'rt') if os.path.exists(p + '.gz') else (open(p) if os.path.exists(p) else None)
rows = []
for d in sorted(glob.glob(os.path.join(runs, 'M26*_T*'))):
    if not os.path.isdir(d): continue
    b = os.path.basename(d); case = b.split('_')[-1]
    st = {}
    p = os.path.join(d, 'run_status.txt')
    if os.path.exists(p):
        for ln in open(p, errors='replace'):
            if '=' in ln: k, v = ln.split('=', 1); st[k.strip()] = v.strip()
    f = op(os.path.join(d, 'global_balance.csv'))
    r = dict(run=b, case=case, status=st.get('status', ''), reached_time_s=st.get('reached_time_s', ''), termination_reason=st.get('termination_reason', ''))
    if f is None:
        r.update(ledger='NO_GLOBAL_BALANCE'); rows.append(r); continue
    with f:
        rd = csv.reader(f); h = [x.strip() for x in next(rd)]
        it_, idt, il, ig, ili = (h.index(k) for k in ('time_s', 'dt_s', 'Ml_out_kg', 'Mg_out_kg', 'Ml_in_kg'))
        li = lo = ln_ = tn = gn = 0.0; n = 0; t0 = t = None
        for row in rd:
            try: t = float(row[it_]); dt = float(row[idt]); ml = float(row[il]); mg = float(row[ig]); li += float(row[ili])
            except (ValueError, IndexError): continue
            if t0 is None: t0 = t
            n += 1
            if ml < 0: ln_ -= ml; tn += dt
            else: lo += ml
            if mg < 0: gn -= mg
    r.update(ledger='OK', steps=n, t_start_s=t0, t_end_s=t, liquid_in_inlet_kg=li, liquid_out_top_kg=lo, liquid_entering_top_kg=ln_,
             entering_over_outflow=(ln_ / lo if lo else ''), entering_over_inlet=(ln_ / li if li else ''), time_liquid_entering_s=tn,
             fraction_of_time_entering=(tn / (t - t0) if t and t > t0 else ''), gas_entering_top_kg=gn)
    rows.append(r); print(b, r['status'], '%.0f s' % (t or 0), 'entering %.2f kg (%.1f %% of outflow, %.1f %% of time)' % (ln_, 100 * ln_ / lo if lo else 0, 100 * tn / (t - t0) if t and t > t0 else 0), flush=True)
keys = []
for r in rows:
    for k in r:
        if k not in keys: keys.append(k)
with open(out, 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=keys); w.writeheader(); w.writerows(rows)
ok = [r for r in rows if r.get('ledger') == 'OK']
print('runs', len(rows), 'with ledger', len(ok), 'completed(status 0)', sum(1 for r in ok if r['status'] == '0'))
c = [r for r in ok if r['status'] == '0']
print('completed runs with liquid entering top > 1 g:', sum(1 for r in c if r['liquid_entering_top_kg'] > 1e-3), 'of', len(c))
