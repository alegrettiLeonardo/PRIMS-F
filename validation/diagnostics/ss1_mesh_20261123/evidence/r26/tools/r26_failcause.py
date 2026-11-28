#!/usr/bin/env python3
"""R26 post-hoc cause attribution of map-run stops (declared post hoc; does not change the frozen classification).
For each stopped run: termination/status, the last rejected proposal (status, cell, stage), and, on the LAST field
snapshot before the stop, per riser cell the Bendiksen state: Fr_j = |j|/sqrt(gD) with j = (1-a)u_l + a u_g, the
critical void fraction a_c = rho_l/((rho_l-rho_g) C0) (C0 = 1.05+0.15 sin(theta) for Fr<3.5, 1.2 above), and the
counts of cells within 0.05 of Fr = 3.5 and with a/a_c > 0.95. Also the junction state (alpha of the last pipe cell
and of the first riser cell).
usage: r26_failcause.py OUT.json RUN_DIR ..."""
import gzip, json, math, os, re, sys
import numpy as np

G, D = 9.81, 0.05254
ff = lambda x: float(re.sub(r'(\d)([+-]\d{3})$', r'\1E\2', x.strip()))


def opn(d, n):
    p = os.path.join(d, n)
    return open(p) if os.path.exists(p) else (gzip.open(p + '.gz', 'rt') if os.path.exists(p + '.gz') else None)


out = {}
for d in sys.argv[2:]:
    n = os.path.basename(d.rstrip('/'))
    st = {l.split('=')[0]: l.split('=', 1)[1].strip() for l in open(os.path.join(d, 'run_status.txt'), errors='replace') if '=' in l}
    r = dict(termination=st.get('termination_reason'), status=st.get('status'), last_rejection=st.get('last_rejection_status'),
             t_end=ff(st.get('reached_time_s', 'nan')))
    f = opn(d, 'rejected_proposals.csv')
    if f:
        h = f.readline().strip().split(','); last = None
        for l in f:
            if l.strip(): last = l
        if last:
            x = last.split(','); c = {k: i for i, k in enumerate(h)}
            r['last_proposal'] = dict(t=ff(x[c['time_s']]), status=x[c['assembly_status']].strip(), index=x[c['extended_index']].strip(), stage=x[c['stage']].strip())
    f = opn(d, 'fields.csv')
    h = f.readline().strip().split(','); c = {k: i for i, k in enumerate(h)}
    rows, tl = [], None
    for l in f:                                  # keep only the last snapshot
        x = l.split(','); t = ff(x[0])
        if tl is None or t != tl:
            if tl is not None and t > tl: rows = []
            tl = t
        rows.append([ff(x[c[k]]) for k in ('s_m', 'theta_rad', 'alpha', 'ul_m_s', 'ug_m_s', 'rhol_kg_m3', 'rhog_kg_m3')])
    F = np.array(rows); s, th, a, ul, ug, rl, rg = F.T
    ri = th > 0
    j = (1 - a) * ul + a * ug; Fr = np.abs(j) / math.sqrt(G * D)
    C0 = np.where(Fr < 3.5, 1.05 + 0.15 * np.sin(th), 1.2); ac = rl / ((rl - rg) * C0)
    rr = dict(t_snapshot=tl, riser_cells=int(ri.sum()),
              n_Fr_band=int((ri & (np.abs(Fr - 3.5) < 0.05)).sum()), Fr_max=float(Fr[ri].max()),
              n_alpha_near_crit=int((ri & (a / ac > 0.95)).sum()), alpha_over_ac_max=float((a / ac)[ri].max()),
              alpha_last_pipe=float(a[~ri][-1]), alpha_first_riser=float(a[ri][0]), alpha_riser_max=float(a[ri].max()),
              j_min_riser=float(j[ri].min()), n_countercurrent_liquid=int((ri & (ul < 0)).sum()))
    r['snapshot'] = rr
    out[n] = r
    lp = r.get('last_proposal', {})
    print(f"{n:<14} {r['termination'][:12]:<12} st {r['status']:<5} rej {r['last_rejection']:<5} t {r['t_end']:7.1f} | last prop {lp.get('status','-')}@{lp.get('index','-')} {lp.get('stage','-'):<5} | "
          f"snap {tl:7.2f}: Fr_max {rr['Fr_max']:.2f} band {rr['n_Fr_band']}  a/ac_max {rr['alpha_over_ac_max']:.3f} nearcrit {rr['n_alpha_near_crit']}  "
          f"a_pipe_end {rr['alpha_last_pipe']:.3f} a_riser0 {rr['alpha_first_riser']:.2e} ul<0 {rr['n_countercurrent_liquid']}")
json.dump(out, open(sys.argv[1], 'w'), indent=1)
