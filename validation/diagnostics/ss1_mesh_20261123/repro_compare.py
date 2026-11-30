#!/usr/bin/env python3
"""Cross-machine reproducibility: compare a rerun monitor with a versioned one.

Usage: repro_compare.py NEW_RUN_DIR REF_MONITOR(.csv|.gz) T_END OUT.json
Compares samples with equal time stamps (same dt history) up to T_END and
reports bitwise equality, max |diff| per column and the first differing row.
"""
import csv, gzip, json, sys


def rows(p):
    op = gzip.open if p.endswith('.gz') else open
    with op(p, 'rt') as f:
        r = list(csv.reader(f))
    return r[0], r[1:]


def main():
    new, ref, tend, out = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
    hn, rn = rows(new.rstrip('/') + '/monitor.csv')
    hr, rr = rows(ref)
    assert hn == hr, 'header mismatch'
    rn = [r for r in rn if float(r[0]) <= tend + 1e-9]
    rr = [r for r in rr if float(r[0]) <= tend + 1e-9]
    n = min(len(rn), len(rr))
    same_times = all(rn[i][0] == rr[i][0] for i in range(n))
    bitwise_rows = sum(rn[i] == rr[i] for i in range(n))
    first_diff = next((i for i in range(n) if rn[i] != rr[i]), None)
    maxd = {}
    for j, h in enumerate(hn):
        d = max(abs(float(rn[i][j]) - float(rr[i][j])) for i in range(n))
        sc = max(abs(float(rr[i][j])) for i in range(n)) or 1.0
        maxd[h] = dict(max_abs=d, max_rel_to_colmax=d / sc)
    res = dict(new=new, ref=ref, t_end=tend, n_new=len(rn), n_ref=len(rr), compared=n,
               identical_time_stamps=same_times, bitwise_identical_rows=bitwise_rows,
               first_differing_row=first_diff,
               first_differing_time=(rr[first_diff][0] if first_diff is not None else None), max_diff=maxd)
    json.dump(res, open(out, 'w'), indent=1)
    keys = ['p_in_Pa', 'Ml_kg', 'Mg_kg', 'mdot_g_base_kg_s', 'alpha_riser_base', 'balance_l_kg']
    print(json.dumps({k: res[k] for k in ('n_new', 'n_ref', 'identical_time_stamps', 'bitwise_identical_rows', 'first_differing_time')}))
    for k in keys:
        print(k, maxd[k])


if __name__ == '__main__':
    main()
