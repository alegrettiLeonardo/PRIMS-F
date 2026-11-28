#!/usr/bin/env python3
"""R26 P2.1: where the gas-flux positivity bound is active (gas_flux_limiter.csv: per accepted step, number of limited
faces and the most-limited face with U2_L, U2_R, Roe/upwind/bound fluxes). Classifies the steps by the gas content of
the most-limited face (evanescent vs. two-phase) and reports the relative excess of the Roe flux over the bound.
usage: r26_limiter_stats.py OUT.json LABEL=RUN_DIR ..."""
import gzip, json, os, re, sys
import numpy as np

ff = lambda x: float(re.sub(r'(\d)([+-]\d{3})$', r'\1E\2', x.strip()))
out = {}
for arg in sys.argv[2:]:
    lab, d = arg.split('=', 1)
    p = os.path.join(d, 'gas_flux_limiter.csv'); f = open(p) if os.path.exists(p) else gzip.open(p + '.gz', 'rt')
    h = f.readline().strip().split(','); c = {k: i for i, k in enumerate(h)}
    A = np.array([[ff(x) for x in l.split(',')] for l in f if l.strip()])
    st = {l.split('=')[0]: l.split('=', 1)[1].strip() for l in open(os.path.join(d, 'run_status.txt'), errors='replace') if '=' in l}
    r = dict(rows=int(len(A)), accepted=int(st.get('accepted_steps', 0)), limited_face_evaluations=int(st.get('gas_flux_limited_face_evaluations', 0)),
             limited_mass_kg=ff(st.get('gas_flux_limited_mass_kg', 'nan')))
    if len(A):
        u2 = np.minimum(A[:, c['U2_L_kg_m3']], A[:, c['U2_R_kg_m3']]); nf = A[:, c['limited_faces']]
        rel = (A[:, c['F2_roe_kg_m2_s']] - A[:, c['bound_kg_m2_s']]) / np.maximum(np.abs(A[:, c['bound_kg_m2_s']]), 1e-300)
        r.update(faces_per_limited_step_mean=float(nf.mean()), faces_max=int(nf.max()))
        bins = {}
        for lo, hi in ((1e-1, 1e9), (1e-3, 1e-1), (1e-8, 1e-3), (0.0, 1e-8)):
            k = (u2 >= lo) & (u2 < hi)
            bins[f'[{lo:g},{hi:g})'] = dict(frac_steps=float(k.mean()), median_rel_excess=float(np.median(rel[k])) if k.any() else None)
        r['most_limited_face_U2_bins'] = bins
        u, n = np.unique(A[:, c['face_left_cell']].astype(int), return_counts=True); o = np.argsort(-n)[:6]
        r['top_faces'] = {int(a): int(b) for a, b in zip(u[o], n[o])}
    out[lab] = r
    print(lab, json.dumps(r))
json.dump(out, open(sys.argv[1], 'w'), indent=1)
