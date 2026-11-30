"""Round 24 (P3): convergence tables from cycles_r24.json (r23_cycles.py): temporal series per scheme/mesh and spatial
series per scheme, apparent orders p = log((T1-T2)/(T2-T3))/log(r), Richardson limits only when the three levels are
monotone and the apparent order lies in [0.5, 3] (otherwise reported as not asymptotic); joint estimate
Q(h, dt) = Q_inf + C_h h^p + C_t dt^q with the measured orders, and the R23 envelope for comparison.
usage: r24_conv_table.py cycles_r24.json OUT.json
"""
import json, math, sys

c = json.load(open(sys.argv[1])); out = {}


def T(k):
    v = c.get(k)
    return v['period_s'] if v and v.get('period_s') else None


def series(name, keys, r, pmin=0.5):
    vals = [T(k) for k in keys]
    rec = {'levels': keys, 'T_s': vals}
    if None in vals or len(vals) < 3:
        rec['status'] = 'incomplete'; out[name] = rec; print(name, vals, 'incomplete'); return rec
    a, b, d = vals[-3:]
    e1, e2 = b - a, d - b
    if e1 == 0 or e2 == 0 or e1 * e2 < 0:
        rec.update(status='non-monotone', order=None)
    else:
        p = math.log(abs(e1 / e2)) / math.log(r)
        rec['order'] = p
        rec['richardson'] = d + e2 / (r ** p - 1) if pmin <= p <= 3 else None
        rec['status'] = 'asymptotic-range' if pmin <= p <= 3 else 'not asymptotic'
    out[name] = rec
    print('%-34s %s  order %s  Richardson %s  %s' % (name, ['%.3f' % v for v in vals], rec.get('order') and round(rec['order'], 2),
                                                      rec.get('richardson') and round(rec['richardson'], 3), rec['status']))
    return rec


series('time, Euler/Roe, N51 (0.125..0.0156)', ['E_N51_dt0.125', 'E_N51_dt0.0625', 'E_N51_dt0.03125', 'E_N51_dt0.015625'], 2)
series('time, Euler/Roe, N51 (0.125..0.03125)', ['E_N51_dt0.125', 'E_N51_dt0.0625', 'E_N51_dt0.03125'], 2)
series('time, BDF2/Roe RESTART, N51 (0.125..0.0156)', ['F_N51_dt0.125', 'F_N51_dt0.0625', 'F_N51_dt0.03125', 'F_N51_dt0.015625'], 2)
series('time, BDF2/Roe RESTART, N51 (0.125..0.03125)', ['F_N51_dt0.125', 'F_N51_dt0.0625', 'F_N51_dt0.03125'], 2)
series('mesh, Euler/Roe, dt 0.0625', ['E_N51_dt0.0625', 'E_N101', 'E_N201'], 2, pmin=0.8)
series('mesh, Euler/Roe, dt 0.0625, with N401', ['E_N101', 'E_N201', 'E_N401'], 2, pmin=0.8)
series('mesh, Euler/MUSCL, dt 0.0625', ['G_N51', 'G_N101', 'G_N201'], 2, pmin=0.8)
series('mesh, BDF2/Roe RESTART, dt 0.0625', ['F_N51_dt0.0625', 'F_N101', 'F_N201'], 2, pmin=0.8)
series('mesh, BDF2/MUSCL RESTART, dt 0.0625', ['H_N51', 'H_N101', 'H_N201'], 2, pmin=0.8)
# temporal correction at N101 (BDF2) from dt 0.0625 -> 0.03125
a, b = T('F_N101'), T('F_N101_dt0.03125')
if a and b:
    out['N101_BDF2_dt_correction_s'] = b - a; print('N101 BDF2: dt 0.0625 -> 0.03125: %+.3f s' % (b - a))
json.dump(out, open(sys.argv[2], 'w'), indent=1)
