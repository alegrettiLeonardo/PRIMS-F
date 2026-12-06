#!/usr/bin/env python3
"""R27.8 P2.5: classify PRIMS_JAC_AUDIT_OUT rows (assembled block Jacobian vs Richardson central differences).

Classes (as R27.3 QUAD_JACOBIAN_QUALIFICATION): A = max relative difference < 1e-9; B = difference <= 10x the
reference error estimate (inconclusive); C = difference > 10x that estimate; Z = gas absent (status -2, not an unknown).
Usage: r278_jac_compare.py OUT.csv jacd.csv [jacq.csv]
Writes one row per (precision, cell_kind) with counts and the worst relative difference and its (cell, component).
"""
import csv
import os
import sys

KIND = {1: 'pipe', 2: 'riser two-phase', 3: 'pipe front cell', 4: 'riser head cell', 5: 'junction cells',
        6: 'boundary cells', 7: 'pipe behind front (liquid)', 8: 'riser above head'}


def classify(path):
    out = {}
    with open(path) as f:
        for r in csv.DictReader(f):
            k = int(r['cell_kind'])
            st = int(r['status'])
            rel = float(r['max_relative_difference'])
            dif = float(r['max_abs_difference'])
            err = float(r['reference_error_estimate'])
            if st == -2:
                c = 'Z'
            elif rel < 1e-9:
                c = 'A'
            elif dif <= 10 * err:
                c = 'B'
            else:
                c = 'C'
            d = out.setdefault(k, {'A': 0, 'B': 0, 'C': 0, 'Z': 0, 'worst': 0.0, 'where': '', 'switch': 0,
                                   'time': float(r['time_s'])})
            d[c] += 1
            if st > 0:
                d['switch'] += 1
            if c != 'Z' and rel > d['worst']:
                d['worst'] = rel
                d['where'] = f"cell {r['cell']} comp {r['component']}"
    return out


def main():
    rows = []
    for tag, p in zip(('real64 h=' + os.environ.get('HD', '1e-5'), 'real128 h=' + os.environ.get('HQ', '1e-12')), sys.argv[2:4]):
        for k, d in sorted(classify(p).items()):
            rows.append([tag, f"{d['time']:.6f}", k, KIND.get(k, '?'), d['A'] + d['B'] + d['C'] + d['Z'], d['A'], d['B'],
                         d['C'], d['Z'], d['switch'], f"{d['worst']:.3e}", d['where']])
    with open(sys.argv[1], 'w', newline='') as f:
        w = csv.writer(f, lineterminator='\n')
        w.writerow(['precision', 'time_s', 'cell_kind', 'kind_name', 'rows', 'A_rel_lt_1e-9', 'B_within_10x_ref_err',
                    'C_beyond_10x_ref_err', 'Z_gas_absent', 'rows_with_nonzero_fd_assembly_code', 'worst_relative',
                    'worst_at'])
        w.writerows(rows)
    for r in rows:
        print(' | '.join(str(x) for x in r))


if __name__ == '__main__':
    main()
