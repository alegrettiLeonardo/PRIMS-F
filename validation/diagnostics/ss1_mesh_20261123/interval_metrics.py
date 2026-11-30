#!/usr/bin/env python3
"""SEAL->SEAL interval metrics with pre-declared events (cycle_metrics.py definitions:
SEAL = mdot_g at the riser base reaches 0 after a positive sample; monitor at 0.1 s).

Usage: interval_metrics.py OUT.json LABEL=RUN_DIR [...]
Per run: events, each SEAL_k -> SEAL_k+1 interval T_k, and over [SEAL_k, SEAL_k+1]
the peak-to-peak pressure dp = max - min at the riser base (p_riser_base_Pa, the
B_SS1 experimental definition "amplitude at riser bottom") and at the inlet
(p_in_Pa, used in round 6). A single interval from a start-up is a transient,
NOT a limit cycle.
"""
import csv, gzip, json, os, sys


def main():
    out = sys.argv[1]; res = {}
    for arg in sys.argv[2:]:
        lab, run = arg.split('=', 1)
        p = run + '/monitor.csv'
        fh = open(p) if os.path.exists(p) else gzip.open(p + '.gz', 'rt')
        r = list(csv.DictReader(fh))
        t = [float(x['time_s']) for x in r]; g = [float(x['mdot_g_base_kg_s']) for x in r]
        pb = [float(x['p_riser_base_Pa']) for x in r]; pi = [float(x['p_in_Pa']) for x in r]
        seals = [t[i] for i in range(1, len(t)) if g[i] <= 0 < g[i - 1]]
        iv = []
        for a, b in zip(seals, seals[1:]):
            idx = [i for i in range(len(t)) if a <= t[i] <= b]
            iv.append(dict(t_seal_s=a, t_next_seal_s=b, T_s=b - a,
                           dp_riser_base_Pa=max(pb[i] for i in idx) - min(pb[i] for i in idx),
                           dp_inlet_Pa=max(pi[i] for i in idx) - min(pi[i] for i in idx),
                           p_riser_base_max_Pa=max(pb[i] for i in idx), p_riser_base_min_Pa=min(pb[i] for i in idx)))
        res[lab] = dict(run=run, t_end_s=t[-1], seals_s=seals, intervals=iv)
        print(lab, 'seals', [round(s, 3) for s in seals], 't_end', round(t[-1], 3))
        for v in iv:
            print('   T=%.3f s  dp_base=%.1f Pa  dp_in=%.1f Pa' % (v['T_s'], v['dp_riser_base_Pa'], v['dp_inlet_Pa']))
    json.dump(res, open(out, 'w'), indent=1)


if __name__ == '__main__':
    main()
