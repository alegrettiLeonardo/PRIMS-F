#!/usr/bin/env python3
"""Round 15 P0.1: module_chexal_1992 (via chexal_probe) against chexal_ref.paper_eval / pclv_nemoto."""
import sys, json, math, subprocess, itertools
sys.path.insert(0, sys.argv[3] if len(sys.argv) > 3 else '.')
from chexal_ref import paper_eval, pclv_nemoto, Domain
probe, out = sys.argv[1], sys.argv[2]
FL = dict(rl=1000.0, d=0.0525018, g=9.8, mul=1e-3, mug=1.8e-5, sigma=0.0728)
RGS = [2.378, 3.6]
THS = [0.0, 13.53, 17.25, 45.0, 79.0, 80.0, 85.0, 87.67, 90.0]       # degrees from vertical
ALS = [1e-6, 1e-3, 0.01, 0.05, 0.1, 0.2, 0.3, 0.4293, 0.45, 0.6, 0.8, 0.9, 0.99, 0.999999]
JLS = [-2.0, -0.5, -0.1, -1e-3, -1e-6, 0.0, 1e-6, 1e-3, 0.1, 0.53, 2.0, 5.0]
JGS = [-2.0, -0.3, -1e-3, 0.0, 1e-6, 1e-3, 0.05, 0.3, 1.0, 5.0, 20.0]
req, meta = [], []
for rg, th, a, jl, jg in itertools.product(RGS, THS, ALS, JLS, JGS):
    thf = math.pi / 2 if th == 0.0 else (90.0 - th) * math.pi / 180.0
    cc = jl < 0 and jg > 0
    for b in ((1, -1) if (cc and th == 0.0) else (0,)):
        req.append('C %r %r %r %r %r %r %r %r %r %r %r %d' % (a, FL['rl'], rg, jl, jg, thf, FL['d'], FL['g'], FL['mul'], FL['mug'], FL['sigma'], b))
        meta.append((rg, th, a, jl, jg, b))
res = subprocess.run([probe], input='\n'.join(req) + '\n', capture_output=True, text=True, check=True).stdout.split('\n')
stat = dict(n=len(meta), ok=0, ok_paper_match=0, domain_both=0, fortran_status={}, max_rel_c0=0.0, max_rel_v=0.0,
            pclv_n=0, pclv_max_rel_c0=0.0, pclv_max_rel_v=0.0, low_equals_high=0, low_n=0, mismatch=[], pclv_diff=[])
high = {}
def rel(x, y):
    return abs(x - y) / max(abs(x), abs(y), 1e-300)
for (rg, th, a, jl, jg, b), line in zip(meta, res):
    t = line.split(); c0, v, st, sig = float(t[0]), float(t[1]), int(t[2]), int(t[3])
    stat['fortran_status'][str(st)] = stat['fortran_status'].get(str(st), 0) + 1
    kw = dict(rg=rg, **FL)
    try:
        pc0, pv = paper_eval(a, jl, jg, th, **kw); pdom = False
    except Domain:
        pdom = True
    except (ZeroDivisionError, OverflowError):
        pdom = None
    key = (rg, th, a, jl, jg)
    if st == 0:
        stat['ok'] += 1
        if b == 1: high[key] = (c0, v)
        if b == -1:
            stat['low_n'] += 1
            if key in high and high[key] == (c0, v): stat['low_equals_high'] += 1
            continue
        if pdom is False:
            r0, r1 = rel(c0, pc0), rel(v, pv)
            if r0 < 1e-12 and r1 < 1e-12: stat['ok_paper_match'] += 1
            else: stat['mismatch'].append(dict(state=key, branch=b, fortran=(c0, v), paper=(pc0, pv)))
            stat['max_rel_c0'] = max(stat['max_rel_c0'], r0); stat['max_rel_v'] = max(stat['max_rel_v'], r1)
        else:
            stat['mismatch'].append(dict(state=key, branch=b, fortran=(c0, v), paper='DOMAIN' if pdom else 'NUMERIC'))
        # PCLV listing (alpha clip inactive on this grid; skip jg == 0 where the listing's RE rule differs)
        try:
            qc0, qv = pclv_nemoto(a, jl, jg, th, **kw)
            stat['pclv_n'] += 1
            r0, r1 = rel(c0, qc0), rel(v, qv)
            if r0 > 1e-12 or r1 > 1e-12:
                stat['pclv_diff'].append(dict(state=key, fortran=(c0, v), pclv=(qc0, qv), rel=(r0, r1)))
            if jg != 0.0 and not (jl == 0.0 and jg < 0):
                stat['pclv_max_rel_c0'] = max(stat['pclv_max_rel_c0'], r0); stat['pclv_max_rel_v'] = max(stat['pclv_max_rel_v'], r1)
        except (Domain, ZeroDivisionError, OverflowError, ValueError):
            pass
    elif st == 61 and jg == 0.0 and jl < 0 and pdom is False:
        stat['jg0_jlneg_inclined_refused'] = stat.get('jg0_jlneg_inclined_refused', 0) + 1
    elif st in (63, 66) and th == 0.0 and jl < 0 and jg > 0:
        stat['vertical_cc_ccfl_search_status'] = stat.get('vertical_cc_ccfl_search_status', 0) + 1
    elif st == 61:
        if pdom: stat['domain_both'] += 1
        else: stat['mismatch'].append(dict(state=key, branch=b, fortran='DOMAIN', paper='OK'))
    elif st not in (62, 64, 65):
        stat['mismatch'].append(dict(state=key, branch=b, fortran=st, paper='DOMAIN' if pdom else 'OK'))
# classify PCLV differences
cls = {}
for dd in stat['pclv_diff']:
    rg, th, a, jl, jg = dd['state']
    k = 'jg==0 (RE rule)' if jg == 0.0 else ('jl==0, jg<0, inclined (both-negative test)' if (jl == 0 and jg < 0) else ('jl<0, jg<0' if jg < 0 else 'other'))
    cls[k] = cls.get(k, 0) + 1
stat['pclv_diff_classes'] = cls
stat['pclv_diff_examples'] = stat['pclv_diff'][:6]; stat['n_pclv_diff'] = len(stat['pclv_diff']); del stat['pclv_diff']
stat['n_mismatch'] = len(stat['mismatch']); stat['mismatch'] = stat['mismatch'][:12]
json.dump(stat, open(out, 'w'), indent=1, default=str)
print(json.dumps({k: v for k, v in stat.items() if k not in ('mismatch', 'pclv_diff_examples')}, indent=1))
for m in stat['mismatch'][:8]: print('MISMATCH', m)
for m in stat['pclv_diff_examples'][:6]: print('PCLVDIFF', m)
