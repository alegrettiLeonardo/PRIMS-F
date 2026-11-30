"""Round 23 (P2): limit-cycle metrics of a set of runs, from monitor.csv and riser_head_exit.csv only.

For each run: P_b minima (local minima separated by > 40 s) after t_skip; period = mean interval of the last
n_cyc cycles, its standard deviation (cycle-to-cycle spread), P_b min / max (means over the same cycles),
void fraction of the tracked head at the outlet (alpha_B of riser_head_exit.csv, median and range over the exits
after t_skip), termination and final time.

usage: r23_cycles.py OUT.json T_SKIP N_CYC LABEL=RUN_DIR [LABEL=RUN_DIR ...]
"""
import json, os, sys
import numpy as np


def minima(t, v, sep=40.0):
    out = []
    for i in range(1, len(t) - 1):
        if v[i] < v[i - 1] and v[i] <= v[i + 1]:
            w = (t > t[i] - sep / 2) & (t < t[i] + sep / 2)
            if v[i] == v[w].min() and (not out or t[i] - t[out[-1]] > sep / 2):
                out.append(i)
    return out


def main():
    out, tskip, ncyc = sys.argv[1], float(sys.argv[2]), int(sys.argv[3])
    res = {}
    for a in sys.argv[4:]:
        lab, d = a.split('=', 1)
        if not os.path.exists(os.path.join(d, 'monitor.csv')):
            print('%-22s missing' % lab); continue
        with open(os.path.join(d, 'monitor.csv')) as f:
            h = f.readline().strip().split(',')
        m = np.genfromtxt(os.path.join(d, 'monitor.csv'), delimiter=',', skip_header=1)
        t = m[:, h.index('time_s')]; pb = m[:, h.index('p_riser_base_Pa')] / 1e5
        im = [i for i in minima(t, pb) if t[i] > tskip]
        tm = t[im]; per = np.diff(tm)[-ncyc:] if len(tm) > 1 else np.array([])
        # P_b maxima between consecutive minima
        mx = [pb[im[k]:im[k + 1]].max() for k in range(len(im) - 1)][-ncyc:]
        st = {}
        if os.path.exists(os.path.join(d, 'run_status.txt')):
            for l in open(os.path.join(d, 'run_status.txt')):
                if '=' in l:
                    k, v = l.strip().split('=', 1); st[k] = v.strip()
        aB = []
        fe = os.path.join(d, 'riser_head_exit.csv')
        if os.path.exists(fe) and os.path.getsize(fe) > 0:
            e = np.genfromtxt(fe, delimiter=',', skip_header=1)
            if e.size:
                e = np.atleast_2d(e); aB = e[e[:, 1] > tskip, 4].tolist()
        r = {'run': d, 't_end_s': float(t[-1]), 'termination': st.get('termination_reason', 'RUNNING'),
             'n_cycles': int(len(per)), 'period_s': float(per.mean()) if len(per) else None,
             'period_std_s': float(per.std(ddof=1)) if len(per) > 1 else None,
             'pb_min_bar': float(np.mean(pb[im][-ncyc:])) if im else None, 'pb_max_bar': float(np.mean(mx)) if mx else None,
             'alpha_B_exit_median': float(np.median(aB)) if aB else None,
             'alpha_B_exit_range': [float(min(aB)), float(max(aB))] if aB else None, 'n_exits': len(aB),
             'mass_balance_max_abs_liquid_kg': st.get('mass_balance_max_abs_liquid_kg'),
             'bdf2_remap_history_restarts': st.get('bdf2_remap_history_restarts'), 'wall_s': st.get('wall_seconds')}
        res[lab] = r
        print('%-22s t_end %6.1f %-10s ncyc %2d T %s +- %s  Pb %.4f..%.4f  alphaB %s %s exits %d' % (
            lab, r['t_end_s'], r['termination'][:10], r['n_cycles'], '%.3f' % r['period_s'] if r['period_s'] else '-',
            '%.3f' % r['period_std_s'] if r['period_std_s'] else '-', r['pb_min_bar'] or 0, r['pb_max_bar'] or 0,
            '%.3f' % r['alpha_B_exit_median'] if aB else '-', '[%.3f %.3f]' % tuple(r['alpha_B_exit_range']) if aB else '', len(aB)))
    json.dump(res, open(out, 'w'), indent=1)


main()
