#!/usr/bin/env python3
"""R27.8: summary of regime_flow_rates.csv (burr_probe_diagnostics) of one or more runs.

Per run: accepted steps, steps with drift cells, max drift cells, steps where a stratified cell is Taitel-Dukler unstable
at its flow rates (n_strat_flow_unstable > 0: the only way rules J3/J4 can leave the legacy path), drift cells
stable by flow rates (absorbing-state signature), trace closure changes (count, first time), drift -> stratified
returns of the last pipe cell (restratification events) and the time spent with the trace in drift.
Usage: r278_flow_audit.py OUT.json RUN_DIR [RUN_DIR ...]
"""
import csv
import json
import os
import sys


def audit(run):
    f = os.path.join(run, 'regime_flow_rates.csv')
    r = csv.reader(open(f))
    h = [x.strip() for x in next(r)]
    ix = {k: h.index(k) for k in ('time_s', 'n_drift', 'n_drift_flow_stable', 'n_drift_no_flow_candidate',
                                  'n_strat_flow_unstable', 'trace_closure', 'k_N0')}
    n = nd = mx = nsu = ndfs = 0
    tr_changes = 0
    tr_first = None
    t_prev = None
    t_tr_drift = 0.0
    last_tr = None
    k_last = None
    restrat = []
    to_drift = []
    first_su = None
    inr = [k for k, c in enumerate(h) if c.startswith('nroots_')]
    nr_max = 0
    nr_multi = 0
    for x in r:
        try:
            nrs = [int(float(x[k])) for k in inr if x[k].strip() and x[k].strip().lower() != 'nan']
        except (ValueError, IndexError):
            nrs = []
        if nrs:
            nr_max = max(nr_max, max(nrs))
            nr_multi += max(nrs) > 1
        try:
            t = float(x[ix['time_s']])
            d = int(float(x[ix['n_drift']]))
            su = int(float(x[ix['n_strat_flow_unstable']]))
            dfs = int(float(x[ix['n_drift_flow_stable']]))
            tr = int(float(x[ix['trace_closure']]))
            k0 = int(float(x[ix['k_N0']]))
        except (ValueError, IndexError):
            continue
        n += 1
        nd += d > 0
        mx = max(mx, d)
        if su > 0:
            nsu += 1
            if first_su is None:
                first_su = t
        ndfs += dfs > 0
        if last_tr is not None and tr != last_tr:
            tr_changes += 1
            if tr_first is None:
                tr_first = t
        if t_prev is not None and last_tr not in (None, 0, 1):
            t_tr_drift += t - t_prev
        if k_last is not None and k0 != k_last:
            (restrat if k0 == 1 else to_drift).append(round(t, 4))
        last_tr, k_last, t_prev = tr, k0, t
    return {'run': os.path.basename(run.rstrip('/')), 'steps': n, 'steps_with_drift_cells': nd,
            'max_drift_cells': mx, 'steps_strat_cell_unstable_by_flow': nsu, 'first_t_strat_unstable_by_flow': first_su,
            'steps_with_drift_cell_stable_by_flow': ndfs, 'trace_closure_changes': tr_changes,
            'first_trace_change_t': tr_first, 'time_trace_in_drift_s': round(t_tr_drift, 3),
            'max_nroots_monitored_cells': nr_max, 'steps_with_multiple_roots': nr_multi,
            'last_pipe_cell_to_drift': len(to_drift), 'last_pipe_cell_restratified': len(restrat),
            'restrat_times_first20': restrat[:20], 'to_drift_times_first20': to_drift[:20]}


def main():
    res = [audit(r) for r in sys.argv[2:]]
    json.dump(res, open(sys.argv[1], 'w'), indent=1)
    for a in res:
        print({k: v for k, v in a.items() if not k.endswith('first20')})


if __name__ == '__main__':
    main()
