"""Round 23: convergence figure of the SS1 period (Burr EOS) from the cycle-metric JSON files of r23_cycles.py.

Left: period against dt at N51 (Euler, BDF2 of round 22, BDF2 + bdf2_remap_history=RESTART), with the Richardson
limits. Right: period against the number of nodes per segment (Euler/Roe and Euler/MUSCL at dt 0.0625 s).
Error bars: cycle-to-cycle standard deviation. One y-axis per panel (same quantity, seconds).

usage: r23_figures.py CONV_DIR OUT.png
"""
import json, os, sys
import matplotlib; matplotlib.use("Agg"); import matplotlib.ticker
import matplotlib.pyplot as plt

INK = '#3d3d3a'; MUTED = '#8a8984'
C = ['#2a6fdb', '#d9622b', '#1f9e74', '#8b5cc7']


def main():
    d, out = sys.argv[1], sys.argv[2]
    a = json.load(open(os.path.join(d, 'cycles_all.json')))
    f = json.load(open(os.path.join(d, 'cycles_F.json')))
    a.update(f)
    fig, ax = plt.subplots(1, 2, figsize=(11, 4.2))
    dts = [0.125, 0.0625, 0.03125]
    series = [('Euler (backward)', ['E_dt0.125', 'E_dt0.0625', 'E_dt0.03125'], 77.94),
              ('BDF2, round 22', ['F_dt0.125', 'F_dt0.0625', 'F_dt0.03125'], None),
              ('BDF2 + RESTART', ['F_RST_dt0.125', 'F_RST_dt0.0625', 'F_RST_dt0.03125'], 77.97)]
    for k, (lab, keys, rich) in enumerate(series):
        T = [a[x]['period_s'] for x in keys]; s = [a[x]['period_std_s'] for x in keys]
        ax[0].errorbar(dts, T, yerr=s, color=C[k], marker='o', ms=6, lw=2, capsize=3, label=lab)
        ax[0].annotate(lab, (dts[0], T[0]), textcoords='offset points', xytext=(6, 0), fontsize=8, color=INK, va='center')
        if rich:
            xo = -0.004 if k == 0 else 0.004
            ax[0].plot([xo], [rich], marker='D', ms=7, color=C[k], mec='white', mew=1.5)
            ax[0].annotate('%.2f' % rich, (xo, rich), textcoords='offset points', xytext=(0, -14 if k == 0 else 8),
                           fontsize=8, color=INK, ha='center')
    ax[0].text(0.0, 77.05, 'Richardson\nlimits', fontsize=8, color=MUTED, ha='center')
    ax[0].set_xlabel('dt_max (s)'); ax[0].set_ylabel('period T (s)'); ax[0].set_xlim(-0.006, 0.16)
    ax[0].set_title('time refinement, N51', fontsize=10, color=INK); ax[0].legend(fontsize=8, frameon=False, loc='upper left')
    ns = [51, 101, 201]
    for k, (lab, keys) in enumerate([('Roe (1st order)', ['E_N51', 'E_N101', 'E_N201']), ('MUSCL van Leer', ['G_N51', 'G_N101', 'G_N201'])]):
        T = [a[x]['period_s'] for x in keys]; s = [a[x]['period_std_s'] for x in keys]
        ax[1].errorbar(ns, T, yerr=s, color=C[k], marker='o', ms=6, lw=2, capsize=3, label=lab)
    ax[1].set_xscale('log'); ax[1].set_xticks(ns); ax[1].set_xticklabels([str(n) for n in ns])
    ax[1].xaxis.set_minor_formatter(matplotlib.ticker.NullFormatter())
    ax[1].set_xlabel('nodes per segment'); ax[1].set_ylabel('period T (s)')
    ax[1].set_title('mesh refinement, Euler, dt 0.0625 s', fontsize=10, color=INK); ax[1].legend(fontsize=8, frameon=False)
    for x in ax:
        x.grid(alpha=0.25); x.spines[['top', 'right']].set_visible(False); x.tick_params(colors=INK)
    fig.suptitle('SS1, Burr isothermal EOS: period of the established cycle (error bars: cycle-to-cycle std)', fontsize=10, color=INK)
    fig.tight_layout(); fig.savefig(out, dpi=140)
    print(out)


main()
