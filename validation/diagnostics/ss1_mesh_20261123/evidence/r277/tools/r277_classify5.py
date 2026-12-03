#!/usr/bin/env python3
"""R27.7 five-regime classifier (STABLE | OSC | SS1 | SS2 | SS3 | INDETERMINATE) for PRIMS-F transient runs.

FROZEN before any R27.7 five-regime run (V5_*/C5_*) was inspected: the criteria dictionary CRIT below is hashed
into CRITERIA_R277_FIVE_REGIME.json (written by --freeze) and every result carries that hash.

Physical basis (Balino, Burr & Nemoto 2010, IJMF 36:643-660, Section 1 definitions after Wordsworth et al. 1998,
and p.656-657): SS1 = gas passage blocked at the riser base during part of the cycle and liquid slug length
L_s >= riser length s_t; SS2 = blocked with L_s < s_t (intermittent gas penetration); SS3 = continuous gas
penetration at the riser base with a cyclic, vigorous blowdown; OSC = cyclic pressure fluctuations WITHOUT the
spontaneous vigorous blowdown; SF / PF / SLUG / BF = STABLE (steady at the scale of the riser). The BBN 1-D model
cannot separate SS3 from OSC (p.657); here the separation is the blowdown indicator: fraction of the riser
liquid inventory expelled in one cycle (vigorous blowdown >= blowdown_frac).

Differences from r26_classify.py (R26): (i) OSC is a regime (R26 'OSCILLATORY' meant 'unstable, not settled');
(ii) a regime is assigned from SUSTAINED cycles (amplitude not decaying, same blocking signature in the last
n_sig cycles); a converged limit cycle (R26 'established') is reported separately and is NOT required;
(iii) a run that did not complete gets RUN_STATUS=FAIL and SIMULATED_REGIME=NONE: FAIL / NOT_RUN / OUT_OF_DOMAIN /
BLOCKED are run states, never regimes. Its pre-stop behaviour is reported as information only.

usage: r277_classify5.py OUT.json RUN_DIR [RUN_DIR ...]
       r277_classify5.py --freeze CRITERIA.json
"""
import hashlib, json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'r26', 'tools'))
from r26_io import open_text, num  # noqa: E402

CRIT = dict(
    version='R277_FIVE_REGIME_V1',
    s_t_m=12.5463,                       # riser length (BBN 2010 p.654)
    block_eps=1e-4,                      # base gas mass flow <= block_eps * mean inlet gas mass flow -> blocked
    block_min_frac=0.01, block_min_s=1.0,  # a cycle is 'blocked' if blocked >= max(1 % T, 1 s)
    stable_pp_bar=0.005,                 # P_b peak-to-peak in the last quarter below this, not growing -> STABLE
    window_start_frac=0.25, window_start_min_s=150.0,
    min_prominence_frac=0.3, min_sep_frac_Tfft=0.4,
    n_sig=5,                             # last n_sig cycles must share the blocking signature
    sustain_ratio=0.5,                   # last-quarter p-p >= sustain_ratio * previous-quarter p-p (not decaying)
    blowdown_frac=0.30,                  # riser liquid expelled per cycle >= 30 % of the cycle maximum -> blowdown
    est_dT=0.01, est_dA=0.02, n_established=5,   # converged limit cycle (reported, not required)
)
REGIMES = ('STABLE', 'OSC', 'SS1', 'SS2', 'SS3', 'INDETERMINATE')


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


def analyse(t, m, c):
    """Cycle features of the window [t0, t_end] of one monitor table."""
    r = {}
    pb = m[:, c['p_riser_base_Pa']] / 1e5
    mg_in = np.nanmean(m[:, c['mdot_g_in_kg_s']]); mg_b = m[:, c['mdot_g_base_kg_s']]
    blocked = mg_b <= CRIT['block_eps'] * mg_in
    jl_out = m[:, c['jl_out_m_s']]; mlr = m[:, c['Ml_riser_kg']]
    t0 = max(CRIT['window_start_frac'] * t[-1], CRIT['window_start_min_s'])
    w = t >= t0
    q = t >= t[-1] - 0.25 * (t[-1] - t0); q2 = (t >= t[-1] - 0.5 * (t[-1] - t0)) & ~q
    r['t_window_s'] = [float(t0), float(t[-1])]
    r['pb_pp_last_quarter_bar'] = float(np.ptp(pb[q])) if q.any() else math.nan
    r['pb_pp_previous_quarter_bar'] = float(np.ptp(pb[q2])) if q2.any() else math.nan
    r['blocked_last_quarter'] = bool(blocked[q].any()) if q.any() else False
    r['blocked_fraction_window'] = float(blocked[w].mean()) if w.any() else math.nan
    Tf = fft_period(t[w], pb[w]) if w.sum() > 64 else None
    r['T_fft_s'] = Tf
    cyc = []
    if Tf:
        idx = minima(t[w], pb[w], CRIT['min_sep_frac_Tfft'] * Tf, CRIT['min_prominence_frac'] * np.ptp(pb[w]))
        tw = t[w]; pw = pb[w]; bw = blocked[w]; jw = jl_out[w]; mw = mlr[w]
        for a, b in zip(idx[:-1], idx[1:]):
            s = slice(a, b + 1); T = tw[b] - tw[a]
            tb = float(np.trapz(bw[s].astype(float), tw[s]))
            cyc.append(dict(t0=float(tw[a]), T=float(T), A=float(pw[s].max() - pw[s].min()),
                            pmin=float(pw[s].min()), pmax=float(pw[s].max()), t_blocked=tb,
                            blocked=bool(tb >= max(CRIT['block_min_frac'] * T, CRIT['block_min_s'])),
                            L_s=float(np.trapz(np.where(bw[s], jw[s], 0.0), tw[s])),
                            riser_liquid_lost_frac=float((mw[s].max() - mw[s].min()) / max(mw[s].max(), 1e-30))))
    r['n_cycles'] = len(cyc)
    est = 0
    for k in range(1, len(cyc)):
        ok = abs(cyc[k]['T'] - cyc[k - 1]['T']) <= CRIT['est_dT'] * cyc[k]['T'] and \
             abs(cyc[k]['A'] - cyc[k - 1]['A']) <= CRIT['est_dA'] * max(cyc[k]['A'], 1e-12)
        est = est + 1 if ok else 0
    r['n_established_tail'] = est
    r['limit_cycle_converged'] = bool(est >= CRIT['n_established'] - 1 and len(cyc) >= CRIT['n_established'])
    if cyc:
        last = cyc[-min(len(cyc), CRIT['n_sig']):]
        for k in ('T', 'A', 'pmin', 'pmax', 't_blocked', 'L_s', 'riser_liquid_lost_frac'):
            r[k + '_mean'] = float(np.mean([x[k] for x in last]))
        r['T_std_s'] = float(np.std([x['T'] for x in last], ddof=1)) if len(last) > 1 else None
        r['cycles'] = cyc[-8:]
    return r, cyc


def decide(r, cyc):
    """Regime from the features of analyse(); order fixed in advance."""
    pp, pp0 = r['pb_pp_last_quarter_bar'], r['pb_pp_previous_quarter_bar']
    if pp < CRIT['stable_pp_bar'] and not (pp > pp0) and not r['blocked_last_quarter']:
        return 'STABLE', 'last-quarter P_b p-p below threshold, not growing, base never blocked'
    if len(cyc) < CRIT['n_sig']:
        return 'INDETERMINATE', f"only {len(cyc)} cycles in the window (< {CRIT['n_sig']})"
    if not (pp >= CRIT['sustain_ratio'] * pp0):
        return 'INDETERMINATE', f"oscillation decaying (p-p {pp:.4f} < {CRIT['sustain_ratio']} x {pp0:.4f} bar)"
    last = cyc[-CRIT['n_sig']:]
    blk = [x['blocked'] for x in last]
    if all(blk):
        if r['L_s_mean'] >= CRIT['s_t_m']:
            return 'SS1', f"blocked every cycle, L_s {r['L_s_mean']:.2f} m >= s_t"
        return 'SS2', f"blocked every cycle, L_s {r['L_s_mean']:.2f} m < s_t"
    if not any(blk):
        bd = [x['riser_liquid_lost_frac'] >= CRIT['blowdown_frac'] for x in last]
        if all(bd):
            return 'SS3', f"continuous gas penetration, blowdown {r['riser_liquid_lost_frac_mean']:.2f} of riser liquid/cycle"
        if not any(bd):
            return 'OSC', f"continuous gas penetration, no vigorous blowdown ({r['riser_liquid_lost_frac_mean']:.2f}/cycle)"
        return 'INDETERMINATE', 'blowdown in some sustained cycles only'
    return 'INDETERMINATE', 'blocked in some sustained cycles only'


def classify(d):
    st = status(d); term = st.get('termination_reason', 'RUNNING' if not st else 'UNKNOWN')
    r = dict(run=os.path.basename(d.rstrip('/')), termination=term, status_code=st.get('status'),
             crit_sha256=crit_hash())
    if not os.path.isdir(d):
        r.update(RUN_STATUS='NOT_RUN', SIMULATED_REGIME='NONE'); return r
    try:
        h, m = table(d, 'monitor.csv')
    except FileNotFoundError:
        r.update(RUN_STATUS='FAIL' if st else 'NOT_RUN', SIMULATED_REGIME='NONE', reason='no monitor.csv'); return r
    c = {k: i for i, k in enumerate(h)}
    t = m[:, c['time_s']]
    r['t_end_s'] = float(t[-1]) if len(t) else 0.0
    if not st:
        r['RUN_STATUS'] = 'RUNNING'
    elif term.upper().startswith('COMPLETED'):
        r['RUN_STATUS'] = 'COMPLETED'
    else:
        r['RUN_STATUS'] = 'FAIL'
    for k in ('regime_cell_changes_total', 'regime_updates_total', 'regime_inconsistent_steps',
              'junction_trace_regime_switches', 'junction_trace_regime_retries',
              'junction_trace_regime_inconsistent_steps', 'junction_trace_regime_drift_steps'):
        if k in st: r[k] = st[k]
    if len(t) < 20:
        r.update(SIMULATED_REGIME='NONE' if r['RUN_STATUS'] != 'COMPLETED' else 'INDETERMINATE', reason='too few samples')
        return r
    feat, cyc = analyse(t, m, c); r.update(feat)
    reg, why = decide(feat, cyc)
    if r['RUN_STATUS'] == 'COMPLETED':
        r['SIMULATED_REGIME'] = reg; r['reason'] = why
    else:
        # FAIL / RUNNING are run states, not regimes; the pre-stop behaviour is information only
        r['SIMULATED_REGIME'] = 'NONE'; r['pre_stop_behaviour'] = reg; r['reason'] = why
    try:
        hf, f = table(d, 'front.csv')
        if len(f):
            ff = f[f[:, hf.index('time_s')] >= feat['t_window_s'][0]]
            r['x_max_m'] = float(np.nanmax(ff[:, hf.index('front_position_m')])) if len(ff) else 0.0
    except (FileNotFoundError, ValueError):
        r['x_max_m'] = None
    return r


if __name__ == '__main__':
    if sys.argv[1] == '--freeze':
        json.dump(dict(criteria=CRIT, criteria_sha256=crit_hash(), regimes=REGIMES), open(sys.argv[2], 'w'), indent=1)
        print(crit_hash()); sys.exit(0)
    out = sys.argv[1]; res = [classify(d) for d in sys.argv[2:]]
    json.dump(dict(criteria=CRIT, criteria_sha256=crit_hash(), results=res), open(out, 'w'), indent=1, default=float)
    for x in res:
        print(f"{x['run']:<20} {x.get('RUN_STATUS', '?'):<9} {x.get('SIMULATED_REGIME', '?'):<13} "
              f"pre {x.get('pre_stop_behaviour', '-'):<13} t_end {x.get('t_end_s', 0):7.1f} "
              f"T {x.get('T_mean', float('nan')):7.2f} A {x.get('A_mean', float('nan')):.3f} "
              f"Ls {x.get('L_s_mean', float('nan')):6.2f} bd {x.get('riser_liquid_lost_frac_mean', float('nan')):.2f} "
              f"cyc {x.get('n_cycles', 0)} | {x.get('reason', '')[:60]}")
