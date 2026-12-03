#!/usr/bin/env python3
"""R27.8 P3.6: event history of an oscillating run (monitor.csv): cycle-by-cycle amplitude of p_riser_base, growth of
the envelope, first gas blockage at the riser base, blockage durations, liquid inventory, and the base gas flow.

Usage: r278_osc_events.py OUT.json RUN_DIR [T_LINEAR_END_S]
Cycles: between successive maxima of p_riser_base separated by at least 5 s (the dominant periods are 20-90 s).
Blockage: blocking_active = 1 (solver flag of the sealed junction face) and, separately, the frozen classifier's rule
mdot_g_base <= 1e-4 * mean inlet gas mass flow (signed and absolute values both reported).
Envelope growth: least squares of ln(peak-to-peak) against cycle mid time over cycles ending before T_LINEAR_END_S.
"""
import csv
import json
import math
import sys


def main():
    out, run = sys.argv[1], sys.argv[2]
    tlin = float(sys.argv[3]) if len(sys.argv) > 3 else 150.0
    t, p, blk, mg, ml_r, ml_p, mgin = [], [], [], [], [], [], []
    with open(run + '/monitor.csv') as f:
        r = csv.reader(f)
        h = [x.strip() for x in next(r)]
        ix = {k: h.index(k) for k in ('time_s', 'p_riser_base_Pa', 'blocking_active', 'mdot_g_base_kg_s', 'Ml_riser_kg',
                                      'Ml_pipe_kg', 'mdot_g_in_kg_s')}
        for row in r:
            try:
                t.append(float(row[ix['time_s']]))
                p.append(float(row[ix['p_riser_base_Pa']]) / 1e5)
                blk.append(int(float(row[ix['blocking_active']])))
                mg.append(float(row[ix['mdot_g_base_kg_s']]))
                ml_r.append(float(row[ix['Ml_riser_kg']]))
                ml_p.append(float(row[ix['Ml_pipe_kg']]))
                mgin.append(float(row[ix['mdot_g_in_kg_s']]))
            except (ValueError, IndexError):
                pass
    n = len(t)
    # maxima of p separated by >= 5 s
    mx = []
    for i in range(1, n - 1):
        if p[i] >= p[i - 1] and p[i] > p[i + 1]:
            if mx and t[i] - t[mx[-1]] < 5.0:
                if p[i] > p[mx[-1]]:
                    mx[-1] = i
            else:
                mx.append(i)
    cyc = []
    for a, b in zip(mx[:-1], mx[1:]):
        seg = p[a:b + 1]
        sb = blk[a:b + 1]
        tb = 0.0
        tl = 0.0
        thr_c = 1e-4 * sum(mgin) / max(len(mgin), 1)
        for k in range(a, b):
            if blk[k]:
                tb += t[k + 1] - t[k]
            if mg[k] <= thr_c:
                tl += t[k + 1] - t[k]
        cyc.append({'t0': round(t[a], 3), 't1': round(t[b], 3), 'period_s': round(t[b] - t[a], 3),
                    'p_max_bar': round(max(seg), 5), 'p_min_bar': round(min(seg), 5),
                    'pp_bar': round(max(seg) - min(seg), 5), 'blocked_s': round(tb, 3), 'low_gas_s': round(tl, 3),
                    'Ml_riser_max_kg': round(max(ml_r[a:b + 1]), 3), 'Ml_riser_min_kg': round(min(ml_r[a:b + 1]), 3),
                    'mdot_g_base_min': min(mg[a:b + 1]), 'any_block': int(any(sb))})
    # first blockage and blockage intervals
    ints = []
    k = 0
    while k < n:
        if blk[k]:
            s = k
            while k < n and blk[k]:
                k += 1
            ints.append([round(t[s], 4), round(t[min(k, n - 1)], 4)])
        k += 1
    gin = sum(mgin) / max(n, 1)
    thr = 1e-4 * gin
    low_signed = [t[i] for i in range(n) if mg[i] <= thr]
    low_abs = [t[i] for i in range(n) if abs(mg[i]) <= thr]
    neg = [t[i] for i in range(n) if mg[i] < 0]
    xs = [0.5 * (c['t0'] + c['t1']) for c in cyc if c['t1'] <= tlin and c['pp_bar'] > 0]
    ys = [math.log(c['pp_bar']) for c in cyc if c['t1'] <= tlin and c['pp_bar'] > 0]
    sig = None
    if len(xs) >= 3:
        mxs, mys = sum(xs) / len(xs), sum(ys) / len(ys)
        sig = sum((x - mxs) * (y - mys) for x, y in zip(xs, ys)) / sum((x - mxs) ** 2 for x in xs)
    res = {'run': run, 't_end_s': t[-1] if t else None, 'samples': n, 'cycles': cyc,
           'envelope_growth_1_s_until': [sig, tlin, len(xs)],
           'blocking_intervals_s': ints[:200], 'n_blocking_intervals': len(ints),
           'first_blocking_s': ints[0][0] if ints else None,
           'mean_inlet_gas_kg_s': gin, 'classifier_threshold_kg_s': thr,
           'first_t_mdot_g_base_le_thr_signed': low_signed[0] if low_signed else None,
           'n_samples_le_thr_signed': len(low_signed), 'n_samples_le_thr_abs': len(low_abs),
           'first_t_negative_mdot_g_base': neg[0] if neg else None, 'n_samples_negative_mdot_g_base': len(neg)}
    with open(out, 'w') as f:
        json.dump(res, f, indent=1)
    print(f"t_end={res['t_end_s']:.1f} cycles={len(cyc)} growth={sig} first_block={res['first_blocking_s']} "
          f"n_block={len(ints)} first_low_signed={res['first_t_mdot_g_base_le_thr_signed']} "
          f"first_neg={res['first_t_negative_mdot_g_base']}")
    for c in cyc:
        print(f"{c['t0']:8.2f} {c['period_s']:7.2f} pp={c['pp_bar']:.4f} blocked={c['blocked_s']:.2f} lowgas={c['low_gas_s']:.2f} "
              f"Mlr={c['Ml_riser_min_kg']:.1f}-{c['Ml_riser_max_kg']:.1f} mgmin={c['mdot_g_base_min']:.2e}")


if __name__ == '__main__':
    main()
