#!/usr/bin/env python3
"""Select junction-face state pairs from a Newton probe and summarize their g(z) scans.

  gscan_case.py pick PROBE.csv OUT_PAIRS.txt   -> pairs: iterates 0,1 and, for each iteration,
                                                  the two adjacent line points with the largest
                                                  |dF3| or a status change
  gscan_case.py summarize GSCAN.csv PAIRS.meta OUT.json

g(z) = Fg(U_L*) - Fg(U_R*(z)) on z = k/200 (z = sqrt(alpha_R*)); the face selection uses the
sign of g at z_c = sqrt(alpha of the riser cell) first, then g0 = g(0) only if g(z_c) < 0.
"""
import csv, json, math, sys


def pick(probe, out):
    rows = list(csv.DictReader(open(probe)))
    meta, pairs = [], []
    def add(r, why):
        pairs.append([float(r[k]) for k in ('UL1', 'UL2', 'UL3', 'UR1', 'UR2', 'UR3')])
        meta.append(dict(why=why, kind=r['kind'], iteration=r['iteration'], lam=r['lambda'], status=r['status'],
                         config=r['config'].strip(), F3=r['F3'].strip()))
    for r in rows:
        if r['kind'] == 'ITER' and r['iteration'] in ('0', '1'):
            add(r, 'iterate')
    its = sorted(set(r['iteration'] for r in rows if r['kind'] == 'LINE'), key=int)[:2]
    for it in its:
        line = sorted([r for r in rows if r['kind'] == 'LINE' and r['iteration'] == it], key=lambda r: float(r['lambda']))
        best, score = None, -1.0
        for a, b in zip(line, line[1:]):
            if a['status'] != b['status']:
                s = 1e300
            else:
                try:
                    s = abs(float(b['F3']) - float(a['F3']))
                except ValueError:
                    s = 0.0
                if not math.isfinite(s):
                    s = 0.0
            if s > score:
                best, score = (a, b), s
        if best:
            add(best[0], 'line_before_jump_it%s' % it); add(best[1], 'line_after_jump_it%s' % it)
    with open(out, 'w') as f:
        for p in pairs:
            f.write(' '.join('%.17e' % v for v in p) + '\n')
    json.dump(meta, open(out + '.meta.json', 'w'), indent=1)
    print('pairs', len(pairs))


def summarize(gscan, metaf, out):
    rows = list(csv.DictReader(open(gscan)))
    meta = json.load(open(metaf))
    res = []
    for i, m in enumerate(meta, start=1):
        rs = [r for r in rows if int(r['pair']) == i]
        z = [float(r['z']) for r in rs]; g = [float(r['g']) for r in rs]
        zc = float(rs[0]['z_c'])
        fin = [(a, b) for a, b in zip(z, g) if math.isfinite(b)]
        roots = [0.5 * (z1 + z2) for (z1, g1), (z2, g2) in zip(fin, fin[1:]) if g1 * g2 < 0]
        gzc = None
        if fin:
            gzc = min(fin, key=lambda t: abs(t[0] - zc))[1]
        e = dict(m, face_status=int(rs[0]['status']), face_config=float(rs[0]['config']), g0_face=rs[0]['g0'].strip(),
                 z_c=zc, g_at_zc=gzc, g_at_0=(g[0] if math.isfinite(g[0]) else None),
                 n_sign_changes=len(roots), roots_z=roots, n_failed_inner=sum(1 for b in g if not math.isfinite(b)),
                 g_min=min(b for _, b in fin) if fin else None, g_max=max(b for _, b in fin) if fin else None)
        res.append(e)
        print('%-26s st=%5s cfg=%s F3=%s | z_c=%.4f g(z_c)=%+.3e g(0)=%s roots=%s failed_inner=%d' % (
            m['why'], rs[0]['status'], rs[0]['config'].strip()[:4], m['F3'][:18], zc, gzc if gzc is not None else float('nan'),
            ('%+.3e' % e['g_at_0']) if e['g_at_0'] is not None else 'NaN', ['%.3f' % r for r in roots], e['n_failed_inner']))
    json.dump(res, open(out, 'w'), indent=1)


if __name__ == '__main__':
    if sys.argv[1] == 'pick':
        pick(sys.argv[2], sys.argv[3])
    else:
        summarize(sys.argv[2], sys.argv[3], sys.argv[4])
