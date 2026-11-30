"""Round 20 (P0.7): summary of the Jacobian audits written with PRIMS_JAC_AUDIT_OUT.

usage: r20_jacobian_audit.py OUT.json AUDIT.csv [AUDIT.csv ...]

Each row of an audit file is one column of the Jacobian (cell, component): the assembled entries of
the three block rows against Richardson-extrapolated central differences of the same residual (same
lagged dissipation and front state). reference_error_estimate is the difference between the two step
sizes: a discrepancy is only meaningful when it exceeds it. Columns are grouped by kind of cell:
 1 regular pipe, 2 regular riser, 3 pipe front cell, 4 riser head cell, 5 next to the junction,
 6 boundary cell, 7 liquid pipe cell downstream of the front, 8 riser cell above the head.
A column is CONSISTENT when the largest difference is below 1e-6 of the largest entry or below ten
times the error estimate of the reference; otherwise it is listed.
"""
import csv, json, sys, collections

KIND = {1: 'oleoduto regular', 2: 'riser regular', 3: 'célula da frente do oleoduto', 4: 'célula da frente do riser', 5: 'vizinha da junção',
        6: 'célula de contorno', 7: 'líquido a jusante da frente', 8: 'riser acima da frente'}
COMP = {1: 'U1', 2: 'U2', 3: 'U3'}


def main():
    out = {}
    for p in sys.argv[2:]:
        rows = list(csv.DictReader(open(p)))
        g = collections.defaultdict(lambda: {'columns': 0, 'consistent': 0, 'max_relative_difference': 0.0, 'max_abs_difference': 0.0,
                                             'max_reference_error': 0.0, 'max_abs_nonlocal': 0.0, 'not_evaluated': 0, 'failed': 0, 'worst': None})
        bad = []
        for r in rows:
            k = (int(r['cell_kind']), int(r['component']))
            e = g[k]; st = int(r['status'])
            if st == -2:
                e['not_evaluated'] += 1; continue
            if st != 0:
                e['failed'] += 1; continue
            e['columns'] += 1
            rel = float(r['max_relative_difference']); d = float(r['max_abs_difference']); er = float(r['reference_error_estimate'])
            ok = rel <= 1e-6 or d <= 10 * er
            e['consistent'] += ok
            if rel > e['max_relative_difference']:
                e['max_relative_difference'] = rel; e['worst'] = {'cell': int(r['cell']), 'U': float(r['U_value']), 'abs_difference': d, 'reference_error': er}
            e['max_abs_difference'] = max(e['max_abs_difference'], d); e['max_reference_error'] = max(e['max_reference_error'], er)
            e['max_abs_nonlocal'] = max(e['max_abs_nonlocal'], float(r['max_abs_nonlocal']))
            if not ok:
                bad.append({'cell': int(r['cell']), 'component': COMP[k[1]], 'kind': KIND[k[0]], 'U': float(r['U_value']), 'relative_difference': rel,
                            'abs_difference': d, 'reference_error': er, 'max_abs_assembled': float(r['max_abs_assembled'])})
        name = p.split('/')[-1]
        out[name] = {'step': int(rows[0]['step']), 'time_s': float(rows[0]['time_s']), 'columns': len(rows),
                     'groups': {'%s / %s' % (KIND[k[0]], COMP[k[1]]): v for k, v in sorted(g.items())},
                     'inconsistent_columns': sorted(bad, key=lambda x: -x['relative_difference'])}
        tot = sum(v['columns'] for v in g.values()); con = sum(v['consistent'] for v in g.values())
        print('%s: step %s t=%.2f s; columns evaluated %d, consistent %d, inconsistent %d, not unknowns %d, failed %d' % (
            name, rows[0]['step'], float(rows[0]['time_s']), tot, con, tot - con, sum(v['not_evaluated'] for v in g.values()), sum(v['failed'] for v in g.values())))
        for k, v in sorted(g.items()):
            if v['columns']:
                print('   %-30s %s: %3d columns, consistent %3d, max rel diff %.2e (abs %.2e, ref err %.2e), nonlocal %.1e' % (
                    KIND[k[0]], COMP[k[1]], v['columns'], v['consistent'], v['max_relative_difference'], v['max_abs_difference'], v['max_reference_error'], v['max_abs_nonlocal']))
        for b in out[name]['inconsistent_columns'][:8]:
            print('   INCONSISTENT cell %d %s (%s) U=%.3e: rel %.2e abs %.2e (ref err %.1e, largest entry %.2e)' % (
                b['cell'], b['component'], b['kind'], b['U'], b['relative_difference'], b['abs_difference'], b['reference_error'], b['max_abs_assembled']))
    json.dump(out, open(sys.argv[1], 'w'), indent=1)


main()
