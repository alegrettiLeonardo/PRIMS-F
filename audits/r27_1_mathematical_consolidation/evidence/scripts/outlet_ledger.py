#!/usr/bin/env python3
"""R27.1 P5: outlet ledger of a finished run - how much liquid/gas ENTERS through the top boundary.
Usage: outlet_ledger.py RUN_DIR OUT_CSV  (streams global_balance.csv[.gz], boundary_conditions.csv[.gz])"""
import sys, os, gzip, csv
def op(d, n):
    p = os.path.join(d, n)
    return gzip.open(p + '.gz', 'rt') if os.path.exists(p + '.gz') else open(p)
d, out = sys.argv[1], sys.argv[2]
r = dict(run=os.path.basename(d.rstrip('/')))
with op(d, 'global_balance.csv') as f:
    rd = csv.reader(f); h = [x.strip() for x in next(rd)]
    it, idt, il, ig, ili, igi = (h.index(k) for k in ('time_s', 'dt_s', 'Ml_out_kg', 'Mg_out_kg', 'Ml_in_kg', 'Mg_in_kg'))
    n = 0; t0 = None; lo = lneg = go = gneg = li = gi = 0.0; tneg_l = tneg_g = 0.0; minl = ming = 0.0
    for row in rd:
        try:
            t = float(row[it]); dt = float(row[idt]); ml = float(row[il]); mg = float(row[ig])
        except (ValueError, IndexError):
            continue
        if t0 is None: t0 = t
        n += 1; li += float(row[ili]); gi += float(row[igi])
        if ml >= 0: lo += ml
        else: lneg += ml; tneg_l += dt; minl = min(minl, ml / dt)
        if mg >= 0: go += mg
        else: gneg += mg; tneg_g += dt; ming = min(ming, mg / dt)
    r.update(steps=n, t_start_s=t0, t_end_s=t, liquid_in_inlet_kg=li, liquid_out_top_kg=lo, liquid_entering_top_kg=-lneg,
             liquid_entering_fraction_of_outflow=(-lneg / lo if lo else float('nan')), time_liquid_entering_s=tneg_l,
             max_liquid_entering_rate_kg_s=-minl, gas_in_inlet_kg=gi, gas_out_top_kg=go, gas_entering_top_kg=-gneg,
             time_gas_entering_s=tneg_g, max_gas_entering_rate_kg_s=-ming)
with op(d, 'boundary_conditions.csv') as f:
    rd = csv.reader(f); h = [x.strip() for x in next(rd)]
    k = h.index('nin_out'); ks = h.index('status_out'); c = {}; cs = {}
    for row in rd:
        try: c[row[k]] = c.get(row[k], 0) + 1; cs[row[ks]] = cs.get(row[ks], 0) + 1
        except IndexError: pass
    r.update(nin_out_counts=';'.join('%s:%d' % kv for kv in sorted(c.items())), status_out_counts=';'.join('%s:%d' % kv for kv in sorted(cs.items())))
new = not os.path.exists(out)
with open(out, 'a', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(r)); 
    if new: w.writeheader()
    w.writerow(r)
for kv in r.items(): print('%-40s %s' % kv)
