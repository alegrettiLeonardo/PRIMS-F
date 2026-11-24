#!/usr/bin/env python3
"""Round 14 P0.5: Lax margin of the H7 liquid-bridge front, lambda_2(U_L1) - s, from the
PRIMS_SEAL_LAX_OUT log of one or more runs (one line per accepted step). The front is a
compressive shock only while the margin is positive; the solver refuses the face (status
1621) when it is not. Also shown: void fraction and gas velocity of the pipe state U_L1 ahead
of the front. Solver outputs only; SI units.

Usage: plot_lax_margin.py OUT.png OUT.json LABEL=LOG.csv [LABEL=LOG.csv ...]
"""
import csv, json, sys

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

PALETTE = ['#2a78d6', '#eb6834', '#1baf7a', '#eda100']


def main():
    out_png, out_json = sys.argv[1], sys.argv[2]
    fig, ax = plt.subplots(3, 1, figsize=(9, 8.5), sharex=False)
    summ = {}
    for k, arg in enumerate(sys.argv[3:]):
        lab, path = arg.split('=', 1)
        rows = [r for r in csv.DictReader(open(path)) if abs(float(r['configuration']) - 7.0) < 0.5 and r['lax_margin_m_s'].strip().lower() != 'nan']
        if not rows:
            summ[lab] = {'H7_steps': 0}
            continue
        t = [float(r['time_s']) for r in rows]; m = [float(r['lax_margin_m_s']) for r in rows]
        a = [float(r['alpha_UL1']) for r in rows]; ug = [float(r['ug_UL1_m_s']) for r in rows]; s = [float(r['front_speed_m_s']) for r in rows]
        c = PALETTE[k % len(PALETTE)]
        t0 = t[0]
        x = [v - t0 for v in t]
        ax[0].plot(x, m, color=c, lw=1.8, label='%s (H7 from t = %.2f s)' % (lab, t0))
        ax[1].plot(x, a, color=c, lw=1.8)
        ax[2].plot(x, ug, color=c, lw=1.8, label='u_g(U_L1) = front speed s' if k == 0 else None)
        summ[lab] = {'H7_steps': len(rows), 't_first_s': t[0], 't_last_s': t[-1], 'margin_first_m_s': m[0], 'margin_last_m_s': m[-1], 'margin_min_m_s': min(m),
                     'alpha_UL1_first': a[0], 'alpha_UL1_last': a[-1], 'ug_UL1_last_m_s': ug[-1], 'front_speed_last_m_s': s[-1]}
    ax[0].axhline(0.0, color='#0b0b0b', lw=0.8)
    ax[0].set_ylabel('lambda_2(U_L1) - s  (m/s)'); ax[0].set_title('Lax margin of the H7 front (the face is refused when it reaches zero)', fontsize=10); ax[0].legend(fontsize=8)
    ax[1].set_ylabel('alpha_g of U_L1 (-)'); ax[1].set_title('void fraction of the pipe state ahead of the front', fontsize=10)
    ax[2].set_ylabel('u_g of U_L1 (m/s)'); ax[2].set_xlabel('time since the SEAL (s)'); ax[2].set_title('gas velocity ahead of the front (= front speed, gas Rankine-Hugoniot)', fontsize=10)
    for a_ in ax:
        a_.grid(alpha=0.3)
    fig.tight_layout(); fig.savefig(out_png, dpi=130)
    json.dump(summ, open(out_json, 'w'), indent=1)
    for k, v in summ.items():
        print(k, v)


if __name__ == '__main__':
    main()
