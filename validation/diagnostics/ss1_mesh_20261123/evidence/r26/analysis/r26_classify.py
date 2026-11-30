#!/usr/bin/env python3
"""R26 P4.5/P5.3 pre-registered regime classifier for PRIMS-F transient runs (frozen BEFORE the R26 map/case results
were inspected; the criteria dictionary CRIT is hashed into evidence/r26/criteria/CRITERIA_R26.json).

Physical basis (Balino, Burr & Nemoto 2010, p.643-644 definitions after Wordsworth et al. 1998; p.656-657 model
criteria): SS1 = gas passage blocked at the riser base during part of the cycle and liquid slug length L_s >= riser
length s_t; SS2 = blocked, L_s < s_t; SS3 = limit cycle with continuous gas penetration at the riser base. L_s is the
integral of the liquid superficial velocity at the riser top over the blocked interval (p.656). The 1-D model cannot
separate SS3 from OSC (p.657); OSCILLATORY is used here for an unstable response that does NOT settle into an
established limit cycle by t_cap. A solver stop is NEVER classified as stable.

usage: r26_classify.py OUT.json RUN_DIR [RUN_DIR ...]
"""
import hashlib, json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from r26_io import open_text, num

CRIT = dict(
    s_t_m=12.5463,                 # riser length (BBN 2010 p.654: s_t = 12.5463 m)
    block_eps=1e-4,                # base gas mass flow <= block_eps * mean inlet gas mass flow -> blocked
    block_min_frac=0.01, block_min_s=1.0,   # a cycle is 'blocked' if blocked >= max(1 % T, 1 s)
    stable_pp_bar=0.005,           # P_b peak-to-peak in the last quarter below this and not growing -> STABLE
    window_start_frac=0.25, window_start_min_s=150.0,
    min_prominence_frac=0.3, min_sep_frac_Tfft=0.4,
    est_dT=0.01, est_dA=0.02, n_established=5,
    t_cap_s=3600.0, t_cap_periods=12,
    constitutive_tokens=['CLOSURE', 'CHEXAL', '1071', 'CCFL', 'NO_ROOT', 'NOROOT', 'DOMAIN'],
)


def crit_hash():
    return hashlib.sha256(json.dumps(CRIT, sort_keys=True).encode()).hexdigest()


def status(d):
    st = {}
    p = os.path.join(d, 'run_status.txt')
    if os.path.exists(p):
        for l in open(p, errors='replace'):
            if '=' in l:
                k, v = l.strip().split('=', 1); st[k.strip()] = v.strip()
    return st


def table(d, name):
    with open_text(d, name) as f:
        h = f.readline().strip().split(',')
        rows = [[num(x) for x in l.rstrip('\n').split(',')] for l in f if l.strip()]
    n = len(h); rows = [r[:n] + [math.nan] * (n - len(r)) for r in rows]
    return h, np.array(rows) if rows else np.zeros((0, n))


def fft_period(t, v):
    tt = np.arange(t[0], t[-1], 0.5); vv = np.interp(tt, t, v); vv = vv - vv.mean()
    if len(vv) < 64 or np.ptp(vv) == 0: return None
    w = np.hanning(len(vv)); F = np.abs(np.fft.rfft(vv * w)); f = np.fft.rfftfreq(len(vv), 0.5)
    F[0] = 0; F[f < 1.0 / (t[-1] - t[0])] = 0
    k = int(np.argmax(F)); return 1.0 / f[k] if f[k] > 0 else None


def minima(t, v, sep, prom):
    idx = []
    for i in range(1, len(v) - 1):
        if v[i] <= v[i - 1] and v[i] < v[i + 1]:
            w = (t >= t[i] - sep) & (t <= t[i] + sep)
            if v[i] > v[w].min(): continue
            if v[w].max() - v[i] < prom: continue
            if idx and t[i] - t[idx[-1]] < sep: continue
            idx.append(i)
    return idx


def classify(d):
    st = status(d); term = st.get('termination_reason', 'RUNNING' if not st else 'UNKNOWN')
    r = dict(run=os.path.basename(d), termination=term, crit_sha256=crit_hash())
    try:
        h, m = table(d, 'monitor.csv')
    except FileNotFoundError:
        r['category'] = 'NUMERICAL_FAILURE'; r['reason'] = 'no monitor.csv'; return r
    c = {k: i for i, k in enumerate(h)}
    t = m[:, c['time_s']]; pb = m[:, c['p_riser_base_Pa']] / 1e5
    r['t_end_s'] = float(t[-1]) if len(t) else 0.0
    if len(t) < 20:
        r['category'] = 'NUMERICAL_FAILURE'; r['reason'] = 'too few samples'; return r
    mg_in = np.nanmean(m[:, c['mdot_g_in_kg_s']]); mg_b = m[:, c['mdot_g_base_kg_s']]
    blocked = mg_b <= CRIT['block_eps'] * mg_in
    jl_out = m[:, c['jl_out_m_s']]; mlr = m[:, c['Ml_riser_kg']]
    t0 = max(CRIT['window_start_frac'] * t[-1], CRIT['window_start_min_s'])
    w = t >= t0
    q = t >= t[-1] - 0.25 * (t[-1] - t0); q2 = (t >= t[-1] - 0.5 * (t[-1] - t0)) & ~q
    pp_last = float(np.ptp(pb[q])) if q.any() else math.nan
    pp_prev = float(np.ptp(pb[q2])) if q2.any() else math.nan
    r.update(pb_pp_last_quarter_bar=pp_last, pb_pp_previous_quarter_bar=pp_prev,
             blocked_fraction_window=float(blocked[w].mean()) if w.any() else math.nan)
    completed = term.upper().startswith('COMPLETED')
    Tf = fft_period(t[w], pb[w]) if w.sum() > 64 else None
    r['T_fft_s'] = Tf
    cyc = []
    if Tf:
        idx = minima(t[w], pb[w], CRIT['min_sep_frac_Tfft'] * Tf, CRIT['min_prominence_frac'] * np.ptp(pb[w]))
        tw = t[w]; pw = pb[w]; bw = blocked[w]; jw = jl_out[w]; mw = mlr[w]
        for a, b in zip(idx[:-1], idx[1:]):
            T = tw[b] - tw[a]; s = slice(a, b + 1)
            tb = np.trapz(bw[s].astype(float), tw[s])
            Ls = float(np.trapz(np.where(bw[s], jw[s], 0.0), tw[s]))
            cyc.append(dict(t0=float(tw[a]), T=float(T), A=float(pw[s].max() - pw[s].min()), pmin=float(pw[s].min()),
                            pmax=float(pw[s].max()), t_blocked=float(tb), L_s=Ls,
                            riser_liquid_lost_frac=float((mw[s].max() - mw[s].min()) / mw[s].max())))
    est = 0
    for k in range(1, len(cyc)):
        ok = abs(cyc[k]['T'] - cyc[k - 1]['T']) <= CRIT['est_dT'] * cyc[k]['T'] and \
             abs(cyc[k]['A'] - cyc[k - 1]['A']) <= CRIT['est_dA'] * max(cyc[k]['A'], 1e-12)
        est = est + 1 if ok else 0
    r['n_cycles'] = len(cyc); r['n_established_tail'] = est
    tcap = max(CRIT['t_cap_s'], CRIT['t_cap_periods'] * (Tf or 0))
    r['t_cap_s'] = tcap
    if cyc:
        last = cyc[-min(len(cyc), CRIT['n_established']):]
        for k in ('T', 'A', 'pmin', 'pmax', 't_blocked', 'L_s', 'riser_liquid_lost_frac'):
            r[k + '_mean'] = float(np.mean([x[k] for x in last]))
        r['T_std_s'] = float(np.std([x['T'] for x in last], ddof=1)) if len(last) > 1 else None
        r['cycles'] = cyc[-8:]
    # front (pipe liquid penetration)
    try:
        hf, f = table(d, 'front.csv')
        if len(f):
            ff = f[f[:, hf.index('time_s')] >= t0]
            r['x_max_m'] = float(np.nanmax(ff[:, hf.index('front_position_m')])) if len(ff) else 0.0
    except FileNotFoundError:
        r['x_max_m'] = None
    # ---- decision (order fixed in advance)
    if not completed:
        tok = ' '.join(f"{k}={v}" for k, v in st.items() if 'status' in k.lower() or 'reason' in k.lower()).upper()
        if not st: r['category'] = 'INDETERMINATE'; r['reason'] = 'run not finished (no run_status)'; return r
        r['category'] = 'CONSTITUTIVE_LIMIT' if any(x in tok for x in CRIT['constitutive_tokens']) else 'NUMERICAL_FAILURE'
        r['reason'] = tok[:300]; return r
    if pp_last < CRIT['stable_pp_bar'] and not (pp_last > pp_prev) and not blocked[q].any():
        r['category'] = 'STABLE'; r['reason'] = 'last-quarter P_b p-p below threshold, not growing, base never blocked'; return r
    if est >= CRIT['n_established'] - 1 and len(cyc) >= CRIT['n_established']:
        last = cyc[-CRIT['n_established']:]
        blk = [x['t_blocked'] >= max(CRIT['block_min_frac'] * x['T'], CRIT['block_min_s']) for x in last]
        if all(blk):
            r['category'] = 'SS1' if r['L_s_mean'] >= CRIT['s_t_m'] else 'SS2'
            r['reason'] = f"blocked every cycle, L_s {r['L_s_mean']:.2f} m vs s_t {CRIT['s_t_m']} m"
        elif not any(blk):
            r['category'] = 'SS3'; r['reason'] = 'established limit cycle, continuous gas penetration at the base'
        else:
            r['category'] = 'INDETERMINATE'; r['reason'] = 'blocked in some established cycles only'
        return r
    if r['t_end_s'] >= tcap:
        r['category'] = 'OSCILLATORY'; r['reason'] = 'unstable, no established limit cycle by t_cap'
    else:
        r['category'] = 'INDETERMINATE'; r['reason'] = f"only {est + 1 if cyc else 0} consecutive similar cycles; extend to t_cap {tcap:.0f} s"
    return r


if __name__ == '__main__':
    out = sys.argv[1]; res = [classify(d) for d in sys.argv[2:]]
    json.dump(dict(criteria=CRIT, criteria_sha256=crit_hash(), results=res), open(out, 'w'), indent=1, default=float)
    for x in res:
        print(f"{x['run']:<18} {x.get('category', '?'):<18} t_end {x.get('t_end_s', 0):7.1f} T {x.get('T_mean', float('nan')):7.2f} "
              f"A {x.get('A_mean', float('nan')):.3f} Ls {x.get('L_s_mean', float('nan')):6.2f} x {x.get('x_max_m') or 0:5.2f} "
              f"est {x.get('n_established_tail', 0)} | {x.get('reason', '')[:70]}")
