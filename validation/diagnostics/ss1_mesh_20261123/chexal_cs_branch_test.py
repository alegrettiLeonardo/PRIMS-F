#!/usr/bin/env python3
"""Round 11 P0.2: branch-by-branch qualification of the complex-step Chexal derivative.

Usage: chexal_cs_branch_test.py DRIVER OUT.json

States are generated around every switch of the cocurrent residual (both sides, relative
distances 1e-2..1e-10), along alpha -> 0+, over inclinations and over the extreme pressures
and velocities of the qualified air-water domain, plus random directions. For each state the
driver (chexal_cs_branch_test.f90) returns the complex-step partials/directional derivative
and a Richardson FD of the real routine; the reference is the INDEPENDENT 60-digit
transcription (scripts/generate_chexal_reference.py: coeff, blended as the solver does).
"""
import json, math, os, random, subprocess, sys
import mpmath as mp
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../scripts'))
from generate_chexal_reference import coeff  # noqa: E402

mp.mp.dps = 60
D, G, ML, MG, SIG = 0.05254, 9.81, 0.89e-3, 1.85e-5, 0.0728
RL = 998.2


def blended(a, jl, jg, theta, props):
    th = 90 - mp.degrees(abs(theta))
    cv, vv = coeff(a, jl, jg, props, horizontal=False)
    if th == 0:
        return cv, vv
    ch, vh = coeff(a, abs(jl), abs(jg), props, horizontal=True)
    fr = (90 - th) / 90
    return fr * cv + (1 - fr) * ch, fr * vv + (1 - fr) * vh


def resid(x, theta):
    a, rl, rg, ul, ug = x
    props = dict(rl=rl, rg=rg, d=mp.mpf(D), g=mp.mpf(G), ml=mp.mpf(ML), mg=mp.mpf(MG), sigma=mp.mpf(SIG))
    jl, jg = (1 - a) * ul, a * ug
    c0, v = blended(a, jl, jg, theta, props)
    return a * (c0 * (jl + jg) + v) - jg


def mp_derivs(x, theta, d):
    xm = [mp.mpf(v) for v in x]; th = mp.mpf(theta)
    out = []
    for k in range(5):
        def g(t, k=k):
            y = list(xm); y[k] = t
            return resid(y, th)
        out.append(mp.diff(g, xm[k]))
    dm = [mp.mpf(v) for v in d]
    out.append(mp.diff(lambda t: resid([xm[i] + t * dm[i] for i in range(5)], th), 0))
    return out


def states():
    S = []
    base = dict(a=0.3, rg=1.9, ul=0.6, ug=1.2, th=math.pi / 2)

    def add(tag, **kw):
        s = dict(base); s.update(kw); s['tag'] = tag; S.append(s)
    for th in (90, 60, 30, 10, 1):
        for a in (1e-1, 1e-3, 1e-6, 1e-9, 1e-12, 1e-15, 1e-18):
            add('alpha0+ th%d' % th, a=a, th=math.radians(th))
    # Re selection switch Re_g = Re_l (u_g chosen so that reg = rel (1 + delta))
    a = 0.3; ul = 0.05
    rel = RL * (1 - a) * ul * D / ML
    for dl in (1e-2, 1e-4, 1e-6, 1e-8, 1e-10, 0.0, -1e-10, -1e-8, -1e-6, -1e-4, -1e-2):
        ug = rel * (1 + dl) * MG / (1.9 * a * D)
        add('Re_g=Re_l d=%g' % dl, a=a, ul=ul, ug=ug)
    # b1 cap and C3 cap (both at Re_l = 60000 ln 4 when Re = Re_l)
    reb = 60000 * math.log(4)
    for dl in (1e-2, 1e-4, 1e-6, 1e-8, 1e-10, 0.0, -1e-10, -1e-8, -1e-6, -1e-4, -1e-2):
        ul = reb * (1 + dl) * ML / (RL * (1 - 0.3) * D)
        add('b1/C3 cap d=%g' % dl, ul=ul, ug=0.5)
    # L cap: vertical alpha_L, horizontal alpha_L (inclined pipe only)
    for th, aL in ((90, (1 / 1.15) ** (1 / 0.45)), (30, (1 / 1.125) ** (1 / 0.6)), (30, (1 / 1.15) ** (1 / 0.45))):
        for dl in (1e-2, 1e-4, 1e-6, 1e-8, 0.0, -1e-8, -1e-6, -1e-4, -1e-2):
            add('L cap th%d d=%g' % (th, dl), a=aL * (1 + dl), th=math.radians(th))
    # j_l -> 0+ (|Re_l| in C3)
    for ul in (1e-2, 1e-4, 1e-6, 1e-8):
        add('jl->0+ ul=%g' % ul, ul=ul)
    # extreme pressures / velocities inside the air-water qualification (rg/rl <= 8.1e-3)
    for rg in (1.2, 4.0, 8.0):
        for ul, ug in ((0.01, 0.05), (3.0, 0.2), (0.3, 20.0)):
            add('extreme rg=%g ul=%g ug=%g' % (rg, ul, ug), rg=rg, ul=ul, ug=ug)
    # outside the branch: countercurrent and alpha = 0 / 1 must be DECLINED (fallback FD)
    add('countercurrent', ul=-0.3)
    add('alpha=0', a=0.0)
    add('alpha=1', a=1.0)
    return S


def main():
    drv, out = sys.argv[1], sys.argv[2]
    random.seed(11)
    S = states()
    lines = []
    for s in S:
        d = [random.uniform(-1, 1) * v for v in (s['a'] or 1.0, RL, s['rg'], abs(s['ul']), s['ug'])]
        s['d'] = d
        x = [s['a'], RL, s['rg'], s['ul'], s['ug']]
        lines.append(' '.join(repr(float(v)) for v in x + [s['th'], D, G, ML, MG, SIG] + d))
    r = subprocess.run([drv], input='\n'.join(lines) + '\n', stdout=subprocess.PIPE, text=True, check=True)
    res = []
    for s, line in zip(S, r.stdout.strip().split('\n')):
        t = line.split()
        st, sg = int(t[0]), int(t[1])
        dcs = [float(v) for v in t[5:11]]; dfd = [float(v) for v in t[11:17]]; stf = int(t[17])
        ssol, dsol = int(t[18]), [float(v) for v in t[19:24]]
        ssolfd, dsolfd = int(t[24]), [float(v) for v in t[25:30]]
        e = dict(tag=s['tag'], status_cs=st, signature=sg, status_fd_mask=stf, solver_cs_status=ssol, solver_fd_status=ssolfd)
        if ssol == 0:
            x = [s['a'], RL, s['rg'], s['ul'], s['ug']]
            ref = mp_derivs(x, s['th'], s['d'])
            e['err_solver_cs'] = max(abs(dsol[k] - float(ref[k])) / (abs(float(ref[k])) + 1e-300) for k in (0, 4))
        if ssolfd == 0:
            x = [s['a'], RL, s['rg'], s['ul'], s['ug']]
            ref = mp_derivs(x, s['th'], s['d'])
            e['err_solver_fd'] = max(abs(dsolfd[k] - float(ref[k])) / (abs(float(ref[k])) + 1e-300) for k in (0, 4))
        if st == 0:
            x = [s['a'], RL, s['rg'], s['ul'], s['ug']]
            ref = mp_derivs(x, s['th'], s['d'])
            scale = [abs(float(ref[k])) + 1e-14 * abs(float(resid([mp.mpf(v) for v in x], mp.mpf(s['th'])))) / max(abs(x[k]), 1e-300) + 1e-300 for k in range(5)]
            scale.append(abs(float(ref[5])) + 1e-300)
            e['err_cs'] = max(abs(dcs[k] - float(ref[k])) / scale[k] for k in range(6))
            ok = [k for k in range(6) if not (stf >> k) & 1]
            e['err_fd'] = max((abs(dfd[k] - float(ref[k])) / scale[k] for k in ok), default=None)
            e['fd_components'] = len(ok)
        res.append(e)
    groups = {}
    for e in res:
        g = e['tag'].split(' d=')[0].split(' ul=')[0].split(' th')[0] if not e['tag'].startswith('L cap') else e['tag'].split(' d=')[0]
        groups.setdefault(g, []).append(e)
    summary = {}
    for g, es in groups.items():
        ok = [e for e in es if e['status_cs'] == 0]
        summary[g] = dict(n=len(es), cs_ok=len(ok), declined=[(e['tag'], e['status_cs']) for e in es if e['status_cs'] != 0],
                          max_err_cs=max((e['err_cs'] for e in ok), default=None),
                          max_err_fd=max((e['err_fd'] for e in ok if e['err_fd'] is not None), default=None),
                          solver_cs_refused=[e['tag'] for e in es if e['solver_cs_status'] != 0],
                          solver_fd_refused=[e['tag'] for e in es if e['solver_fd_status'] != 0],
                          max_err_solver_cs=max((e['err_solver_cs'] for e in es if 'err_solver_cs' in e), default=None),
                          max_err_solver_fd=max((e['err_solver_fd'] for e in es if 'err_solver_fd' in e), default=None))
    json.dump(dict(summary=summary, samples=res), open(out, 'w'), indent=1)
    f = lambda v: '%.2e' % v if v is not None else '-'
    for g, v in summary.items():
        print('%-24s n=%2d cs_ok=%2d err_cs=%s err_fdR=%s | solver CS: err=%s refused=%s | solver FD: err=%s refused=%d' % (
            g, v['n'], v['cs_ok'], f(v['max_err_cs']), f(v['max_err_fd']), f(v['max_err_solver_cs']),
            [t.split(' ')[-1] for t in v['solver_cs_refused']], f(v['max_err_solver_fd']), len(v['solver_fd_refused'])))


if __name__ == '__main__':
    main()
