#!/usr/bin/env python3
"""Round 14 P1.2 / P1.3: the short re-seal after the first gas penetration and the backward
Euler steps of the hybrid BDF2.

For every run (solver outputs only):
  - junction events (SEAL = H4 -> H7, PEN = H7 -> H4) from junction_transmission.csv;
  - minimum of the junction gas mass flux G_g* in the 6 s after the first PEN (a re-seal is
    G_g* = 0, i.e. configuration H7 again);
  - cycle measures: T = second long SEAL - first SEAL, dp = range of p_riser_base in between;
  - mass-balance closure (max |balance| of monitor.csv);
  - for BDF2 runs (bdf2_steps.csv): number of backward-Euler steps by reason and by junction
    configuration, and their distribution in time relative to the events.

Usage: reseal_analysis.py OUT.json OUT.png LABEL=RUN_DIR [LABEL=RUN_DIR ...]
       (a label starting with 'BE' goes to the first panel, any other to the second)
"""
import collections
import csv
import json
import os
import sys

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

PALETTE = ['#2a78d6', '#eb6834', '#1baf7a', '#eda100', '#8a5cd6', '#d64a7b', '#3aa7c4', '#6b7785']
RESEAL_MIN_S = 0.2   # a SEAL followed by a PEN is called a re-seal when it follows a PEN by less than 10 s


def analyse(run):
    jt = list(csv.DictReader(open(os.path.join(run, 'junction_transmission.csv'))))
    t = [float(r['time_s']) for r in jt]; g = [float(r['Gg_star_kg_m2_s']) for r in jt]
    cfg = [int(round(float(r['configuration']))) for r in jt]
    ev = [(t[k], 'SEAL' if cfg[k] == 7 else 'PEN') for k in range(1, len(jt)) if cfg[k] != cfg[k - 1]]
    d = dict(events=[(round(a, 3), b) for a, b in ev])
    pens = [a for a, b in ev if b == 'PEN']; seals = [a for a, b in ev if b == 'SEAL']
    reseal = [(s, min([p for p in pens if p > s] or [float('nan')])) for s in seals if any(0 < s - p < 10.0 for p in pens)]
    d['reseal'] = [dict(t_seal_s=a, t_pen_s=b, duration_s=b - a, lag_after_first_pen_s=a - pens[0]) for a, b in reseal if b == b]
    long_seals = [s for s in seals if not any(0 < s - p < 10.0 for p in pens)]
    if pens:
        win = [(a, b) for a, b in zip(t, g) if pens[0] + 0.3 <= a <= pens[0] + 6.0]
        if win:
            tm, gm = min(win, key=lambda x: x[1]); d.update(min_Gg_after_first_PEN=gm, t_min_s=tm, lag_min_s=tm - pens[0])
    mon = list(csv.DictReader(open(os.path.join(run, 'monitor.csv'))))
    d['max_abs_balance_l_kg'] = max(abs(float(m['balance_l_kg'])) for m in mon); d['max_abs_balance_g_kg'] = max(abs(float(m['balance_g_kg'])) for m in mon)
    if len(long_seals) > 1:
        pb = [float(m['p_riser_base_Pa']) for m in mon if long_seals[0] <= float(m['time_s']) <= long_seals[1]]
        d.update(T_step_s=long_seals[1] - long_seals[0], dp_kPa=(max(pb) - min(pb)) / 1e3, seal1_s=long_seals[0], seal2_s=long_seals[1])
    if pens:
        d['first_pen_s'] = pens[0]
    s = dict(l.strip().split('=', 1) for l in open(os.path.join(run, 'run_status.txt')) if '=' in l)
    d.update(end_s=float(s['reached_time_s']), accepted=int(s['accepted_steps']), rejected=int(s['rejected_steps']), cpu_s=float(s['cpu_seconds']), termination=s['termination_reason'].strip())
    p = os.path.join(run, 'bdf2_steps.csv')
    euler_t = []
    if os.path.exists(p):
        st = list(csv.DictReader(open(p)))
        be = [r for r in st if r['method'].strip() == 'BE']
        euler_t = [float(r['time_s']) for r in be]

        def phase(x):
            last = [(a, b) for a, b in ev if a <= x + 1e-9]
            if not last:
                return 'before the first SEAL (H4)'
            a, b = last[-1]
            if b == 'SEAL':
                return 'sealed, first 2 s after a SEAL' if x - a <= 2.0 else 'sealed, later'
            return 'open, first 6 s after a PEN' if x - a <= 6.0 else 'open, later'
        d['bdf2'] = dict(steps=len(st), euler=len(be), euler_fraction=len(be) / max(len(st), 1),
                         by_reason=dict(collections.Counter(r['reason'].strip() for r in be)),
                         by_configuration=dict(collections.Counter('H%d' % int(round(float(r['configuration']))) for r in be)),
                         by_phase=dict(collections.Counter(phase(x) for x in euler_t)))
    return d, (t, g, euler_t)


def main():
    out_json, out_png = sys.argv[1], sys.argv[2]
    res = {}; series = {}
    for arg in sys.argv[3:]:
        lab, run = arg.split('=', 1)
        if not os.path.exists(os.path.join(run, 'run_status.txt')):
            print('%-24s not finished' % lab); continue
        res[lab], series[lab] = analyse(run)
        d = res[lab]
        print('%-24s events %s | min Gg* %s | re-seal %s | T %s dp %s | bal %.1e/%.1e | %d/%d end %.2f | %s' % (
            lab, d['events'], ('%.3e at +%.2f s' % (d['min_Gg_after_first_PEN'], d['lag_min_s'])) if 'lag_min_s' in d else '-',
            ['%.2f s from +%.2f s' % (r['duration_s'], r['lag_after_first_pen_s']) for r in d['reseal']] or 'none',
            ('%.3f' % d['T_step_s']) if 'T_step_s' in d else '-', ('%.3f' % d['dp_kPa']) if 'dp_kPa' in d else '-',
            d['max_abs_balance_l_kg'], d['max_abs_balance_g_kg'], d['accepted'], d['rejected'], d['end_s'], json.dumps(d.get('bdf2', {}))))
    json.dump(res, open(out_json, 'w'), indent=1)
    groups = [('backward Euler', [k for k in series if k.startswith('BE')]), ('hybrid BDF2', [k for k in series if not k.startswith('BE')])]
    fig, ax = plt.subplots(3, 1, figsize=(9.5, 10.5))
    for a_, (title, labs) in zip(ax[:2], groups):
        for k, lab in enumerate(labs):
            t, g, _ = series[lab]; t0 = res[lab].get('first_pen_s')
            if t0 is None:
                continue
            x = [v - t0 for v in t]; sel = [i for i, v in enumerate(x) if -0.5 <= v <= 6.0]
            a_.plot([x[i] for i in sel], [g[i] for i in sel], color=PALETTE[k % len(PALETTE)], lw=1.6, marker='o', ms=2.5, label=lab)
        a_.set_yscale('symlog', linthresh=1e-3); a_.axhline(0.0, color='#0b0b0b', lw=0.8)
        a_.set_ylabel('G_g* at the junction (kg/m2/s)'); a_.set_title('%s: junction gas flux after the first penetration (zero = sealed again)' % title, fontsize=10)
        a_.legend(fontsize=7, ncol=2); a_.grid(alpha=0.3)
    ax[1].set_xlabel('time since the first PEN (s)')
    labs = [k for k in series if series[k][2]]
    for k, lab in enumerate(labs):
        e = series[lab][2]
        ax[2].plot(e, [k] * len(e), ls='none', marker='|', ms=12, color=PALETTE[k % len(PALETTE)])
        for tt, w in res[lab]['events']:
            ax[2].plot([tt], [k], ls='none', marker='v' if w == 'SEAL' else '^', ms=6, color='#0b0b0b')
    ax[2].set_yticks(range(len(labs))); ax[2].set_yticklabels(labs, fontsize=7); ax[2].set_ylim(-0.6, len(labs) - 0.4)
    ax[2].set_xlabel('time (s)'); ax[2].set_title('hybrid BDF2: backward-Euler steps (ticks); junction events: SEAL (down triangle), PEN (up triangle)', fontsize=10); ax[2].grid(alpha=0.3)
    fig.tight_layout(); fig.savefig(out_png, dpi=130)


if __name__ == '__main__':
    main()
