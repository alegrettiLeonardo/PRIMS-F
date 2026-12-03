#!/usr/bin/env python3
"""R27.8: root convention check of burr_probe_basis='FLOW_RATES' (regime_flow_rates.csv, 4 monitored pipe cells).
For stratified cells (k = 1) the identity of the derivation says alpha(U) is a root of the flow-rate equilibrium; this
counts how often alpha(U) equals the selected (largest-alpha) root, separately for 1 and 2 roots, and the drift samples
with 2 roots. Usage: r278_root_check.py RUN_DIR [RUN_DIR ...]
"""
import csv
import math
import sys

for run in sys.argv[1:]:
    r = csv.reader(open(run + '/regime_flow_rates.csv'))
    h = [x.strip() for x in next(r)]
    s = {'strat_nr1': 0, 'strat_nr1_match': 0, 'strat_nr2': 0, 'strat_nr2_match': 0, 'drift_nr1': 0, 'drift_nr2': 0,
         'drift_nr0': 0, 'max_mismatch': 0.0}
    for x in r:
        for c in ('N-3', 'N-2', 'N-1', 'N0'):
            try:
                k = int(float(x[h.index('k_' + c)]))
                a = float(x[h.index('alpha_' + c)])
                al = float(x[h.index('alpha_s_' + c)])
                nr = int(float(x[h.index('nroots_' + c)]))
            except (ValueError, IndexError):
                continue
            if k == 1 and not math.isnan(al):
                key = 'strat_nr%d' % min(nr, 2)
                if key in s:
                    s[key] += 1
                    if abs(a - al) < 1e-8:
                        s[key + '_match'] += 1
                    else:
                        s['max_mismatch'] = max(s['max_mismatch'], abs(a - al))
            elif k != 1:
                s['drift_nr%d' % min(max(nr, 0), 2)] += 1
    print(run.rstrip('/').split('/')[-1], s)
