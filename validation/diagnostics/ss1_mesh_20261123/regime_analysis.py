#!/usr/bin/env python3
"""Round 16: junction events, base pressure, gas flux through the junction face and extent of the
non-stratified zone of the pipe for runs with closure_selection FIXED or DYNAMIC_BURR.
Usage: regime_analysis.py OUT.json OUT.png LABEL=RUN_DIR [LABEL=RUN_DIR ...]"""
import sys, csv, json, os
out, png = sys.argv[1:3]
runs = [a.split('=', 1) for a in sys.argv[3:]]
LP = 57.4
COL = ['#2a78d6', '#eb6834', '#1baf8f', '#eda200', '#e87ba9', '#4b3fb8']
res = {}; ser = {}
for lab, d in runs:
    mon = list(csv.reader(open(d + '/monitor.csv'))); h = [x.strip() for x in mon[0]]; ix = {k: i for i, k in enumerate(h)}
    t = [float(r[0]) for r in mon[1:]]; pb = [float(r[ix['p_riser_base_Pa']]) for r in mon[1:]]; ape = [float(r[ix['alpha_pipe_end']]) for r in mon[1:]]
    jt = [{k.strip(): v for k, v in r.items()} for r in csv.DictReader(open(d + '/junction_transmission.csv'))]
    tj = [float(r['time_s']) for r in jt]; gg = [float(r['Gg_star_kg_m2_s']) for r in jt]; gl = [float(r['Gl_star_kg_m2_s']) for r in jt]
    cf = [int(float(r['configuration'])) if r['configuration'].strip() not in ('', 'NaN') else 0 for r in jt]
    ev = [(('SEAL' if c == 7 else 'PEN'), tt) for tt, c, p in zip(tj[1:], cf[1:], cf[:-1]) if c != p and c in (4, 7)]
    st = {}
    for line in open(d + '/run_status.txt'):
        if '=' in line: k, v = line.split('=', 1); st[k.strip()] = v.strip()
    npipe = None; tr = []; nd = []; fd = []; upd = 0; inc = 0
    if os.path.exists(d + '/regime.csv'):
        for r in csv.reader(open(d + '/regime.csv')):
            if r[0] == 'step': continue
            tr.append(float(r[1])); nd.append(int(r[2])); fd.append(int(r[3])); npipe = len(r[7].strip())
            inc += int(r[5].strip() == 'F')
    ds = LP / npipe if npipe else None
    seals = [x for k, x in ev if k == 'SEAL']
    cyc = []
    for a, b in zip(seals, seals[1:]):
        w = [p for tt, p in zip(t, pb) if a <= tt < b]
        if w: cyc.append(dict(t_seal=a, T=b - a, dp_bar=(max(w) - min(w)) / 1e5))
    tail = [p for tt, p in zip(t, pb) if tt >= t[-1] - 40.0]
    tailg = [g for tt, g in zip(tj, gg) if tt >= tj[-1] - 40.0]
    res[lab] = dict(run=os.path.basename(d), reached_time_s=float(st.get('reached_time_s', 'nan')), termination=st.get('termination_reason'),
                    accepted=int(st.get('accepted_steps', 0)), rejected=int(st.get('rejected_steps', 0)),
                    regime_updates_total=int(st.get('regime_updates_total', 0)), regime_inconsistent_steps=int(st.get('regime_inconsistent_steps', 0)),
                    events=[dict(kind=k, t=x) for k, x in ev[:60]], n_seals=len(seals), seal_to_seal=cyc,
                    p_base_min_bar=min(pb) / 1e5, p_base_max_bar=max(pb) / 1e5,
                    last_40s=dict(p_base_swing_bar=(max(tail) - min(tail)) / 1e5, Gg_min=min(tailg), Gg_max=max(tailg), Gg_mean=sum(tailg) / len(tailg)),
                    drift_zone_max_m=(max(nd) * ds if nd else 0.0), drift_zone_end_m=(nd[-1] * ds if nd else 0.0), n_pipe=npipe,
                    first_drift_time_s=next((x for x, n in zip(tr, nd) if n > 0), None))
    ser[lab] = (t, pb, tj, gg, tr, [n * ds for n in nd] if nd else [])
json.dump(res, open(out, 'w'), indent=1)
for lab in res:
    r = res[lab]
    print('%-18s t=%.1f %s acc=%d rej=%d upd=%d inc=%d seals=%d p[%.3f,%.3f] last40: swing=%.3f bar Gg=[%.3g,%.3g] zone max=%.2f end=%.2f m' % (
        lab, r['reached_time_s'], r['termination'], r['accepted'], r['rejected'], r['regime_updates_total'], r['regime_inconsistent_steps'], r['n_seals'],
        r['p_base_min_bar'], r['p_base_max_bar'], r['last_40s']['p_base_swing_bar'], r['last_40s']['Gg_min'], r['last_40s']['Gg_max'], r['drift_zone_max_m'], r['drift_zone_end_m']))
    print('     events:', ' '.join('%s@%.1f' % (e['kind'], e['t']) for e in r['events'][:14]), '| cycles:', ' '.join('T=%.1f/dp=%.2f' % (c['T'], c['dp_bar']) for c in r['seal_to_seal'][:8]))
try:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig, ax = plt.subplots(3, 1, figsize=(10, 8), sharex=True)
    for k, (lab, _) in enumerate(runs):
        t, pb, tj, gg, tr, zl = ser[lab]; c = COL[k % len(COL)]
        ax[0].plot(t, [p / 1e5 for p in pb], color=c, lw=1.6, label=lab)
        ax[1].plot(tj, gg, color=c, lw=1.6)
        if zl: ax[2].plot(tr, zl, color=c, lw=1.6)
    ax[0].set_ylabel('pressão na base do riser (bar)'); ax[0].legend(fontsize=8, frameon=False, ncol=2)
    ax[1].set_ylabel('fluxo de gás na face da junção (kg/m²s)'); ax[1].axhline(0.13244, color='#52514e', lw=1, ls='--')
    ax[1].text(1, 0.137, 'gás injetado', fontsize=8, color='#52514e')
    ax[2].set_ylabel('zona não estratificada do oleoduto (m)'); ax[2].set_xlabel('tempo (s)')
    for b in ax: b.grid(alpha=.25)
    fig.tight_layout(); fig.savefig(png, dpi=130)
except Exception as e:      # noqa
    print('plot skipped', e)
