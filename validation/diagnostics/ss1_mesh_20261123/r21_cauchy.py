"""Round 21: Cauchy differences of fixed-step sequences (each method against its own next refinement) and the
difference between the two finest runs of BE and BDF2, fixtures G1-G3. Same error measure as r21_temporal_order.py.
usage: r21_cauchy.py RUNS_DIR PREFIX [PREFIX ...]"""
import os, re, sys, types
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'r21_temporal_order.py')).read()
src = src[:src.rindex('\nmain()')]
m = types.ModuleType('to'); exec(compile(src, 'r21_temporal_order.py', 'exec'), m.__dict__)
R = sys.argv[1]
for pre in sys.argv[2:]:
    runs = {}
    for name in os.listdir(R):
        mm = re.match(r'%s_(BE|BDF2)_dt([0-9.]+)$' % pre, name)
        if mm and os.path.isfile(os.path.join(R, name, 'checkpoint.dat')) and m.status(os.path.join(R, name)).get('termination_reason') == 'COMPLETED':
            runs[(mm.group(1), float(mm.group(2)))] = os.path.join(R, name)
    print('==', pre)
    U = {k: m.ckpt(v) for k, v in runs.items()}
    sc = [max(abs(u[c]) for u in next(iter(U.values()))) for c in range(3)]
    def e(a, b):
        return max(abs(U[a][i][c] - U[b][i][c]) / sc[c] for i in range(len(U[a])) for c in range(3))
    for meth in ('BE', 'BDF2'):
        dts = sorted([k[1] for k in runs if k[0] == meth], reverse=True)
        prev = None
        for x, y in zip(dts, dts[1:]):
            d = e((meth, x), (meth, y))
            print('  %-4s |U(%g) - U(%g)| = %.3e%s' % (meth, x, y, d, ('  ratio %.2f' % (prev / d)) if prev else ''))
            prev = d
    common = sorted({k[1] for k in runs if ('BE', k[1]) in runs and ('BDF2', k[1]) in runs})
    for dt in common:
        print('  BE vs BDF2 at dt=%g: %.3e' % (dt, e(('BE', dt), ('BDF2', dt))))
