"""Round 21 P0.5: compare Jacobian audits at the same exact state (double FD steps, minmod, quadruple precision)."""
import csv, os, sys
Q = sys.argv[1]
files = sys.argv[2:]
D = {}
for f in files:
    p = os.path.join(Q, f)
    if os.path.isfile(p):
        D[f] = {(int(r['cell']), int(r['component'])): r for r in csv.DictReader(open(p))}
def bad(r):
    return float(r['max_relative_difference']) > 1e-6 and float(r['max_abs_difference']) > 10 * float(r['reference_error_estimate'])
for f, R in D.items():
    st = [r for r in R.values() if int(r['status']) == 0]
    ev = [r for r in st if int(r['component']) == 2 and 0 < float(r['U_value']) < 1e-12]
    ne = [r for r in st if r not in ev]
    print('%-34s cols %3d | evanescent %2d inconsistent %2d max rel %.2e | other %3d inconsistent %2d max rel %.2e' % (
        f, len(st), len(ev), sum(bad(r) for r in ev), max([float(r['max_relative_difference']) for r in ev] or [0]),
        len(ne), sum(bad(r) for r in ne), max([float(r['max_relative_difference']) for r in ne] or [0])))
keys = [(2, 1), (66, 1), (67, 1), (67, 3), (80, 1), (80, 3), (100, 3), (75, 2), (80, 2), (101, 2)]
for k in keys:
    print('cell %3d U%d: ' % k + ' | '.join('%s asm=%.10e rel=%.2e' % (f.split('_h')[0].replace('ev_', '') + '_h' + f.split('_h')[1][:-4] if '_h' in f else f, float(R[k]['max_abs_assembled']), float(R[k]['max_relative_difference'])) for f, R in D.items() if k in R))
