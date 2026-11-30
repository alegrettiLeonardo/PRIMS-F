#!/usr/bin/env python3
"""R26 P4.3 momentum audit of established limit cycles (solver ledger, no re-derivation).
Per segment (pipe, riser) the solver writes per accepted step (momentum_ledger.csv, Pa = N/m^2 per unit area):
  d(I3)/dt = F3_left - F3_right + S_grav + S_fric - R3,  F3 = p + rho_l(1-a)u_l^2 + rho_g a u_g^2 (face momentum flux).
Here: inertia = d(I3)/dt (central differences on the accepted steps), gravity, friction, net face flux; the net
convective flux of the riser (base cell minus top cell, rho_l(1-a)u_l^2 + rho_g a u_g^2 from the field snapshots) is
split off the net face flux, the rest being the pressure difference. Statistics over the last N_CYC cycles (window from
the P_b minima, as r26_classify): mean, RMS of the fluctuation, min/max. Ledger closure max|R3| reported.
usage: r26_momentum_audit.py OUT_JSON OUT_PNG N_CYC LABEL=RUN_DIR ..."""
import gzip, json, os, sys
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

PAL = ['#2a78d6', '#eb6834', '#1baf7a', '#eda100']
INK, INK2 = '#0b0b0b', '#52514e'


def rd(d, name, cols=None):
    p = os.path.join(d, name)
    f = open(p) if os.path.exists(p) else gzip.open(p + '.gz', 'rt')
    h = f.readline().strip().split(',')
    idx = [h.index(c) for c in cols] if cols else list(range(len(h)))
    rows = []
    for l in f:
        x = l.rstrip('\n').split(',')
        try: rows.append([float(x[i]) for i in idx])
        except (ValueError, IndexError): pass
    return np.array(rows), [h[i] for i in idx]


def window(d, ncyc):
    m, h = rd(d, 'monitor.csv', ['time_s', 'p_riser_base_Pa'])
    t, pb = m[:, 0], m[:, 1] / 1e5
    t0 = max(0.25 * t[-1], 150.0); w = t >= t0
    tt = np.arange(t[w][0], t[w][-1], 0.25); vv = np.interp(tt, t[w], pb[w]) - pb[w].mean()
    F = np.abs(np.fft.rfft(vv * np.hanning(len(vv)))); f = np.fft.rfftfreq(len(vv), 0.25); F[0] = 0
    T = 1 / f[np.argmax(F)]
    tw, pw = t[w], pb[w]; mins = []
    for i in range(1, len(pw) - 1):
        if pw[i] <= pw[i - 1] and pw[i] < pw[i + 1]:
            s = (tw > tw[i] - 0.4 * T) & (tw < tw[i] + 0.4 * T)
            if pw[i] <= pw[s].min() and pw[s].max() - pw[i] > 0.3 * np.ptp(pw) and (not mins or tw[i] - mins[-1] > 0.4 * T):
                mins.append(tw[i])
    mins = mins[-(ncyc + 1):]
    return mins[0], mins[-1], T, len(mins) - 1


def audit(d, ncyc):
    a, b, T, n = window(d, ncyc)
    L, h = rd(d, 'momentum_ledger.csv')
    c = {k: i for i, k in enumerate(h)}
    t = L[:, c['time_s']]; s = (t >= a - 5) & (t <= b + 5); L = L[s]; t = L[:, c['time_s']]
    out = dict(run=d, t0=a, t1=b, T_fft=T, n_cycles=n)
    seg = {}
    for sg, fl, fr in (('pipe', 'F3_in_Pa', 'F3_junction_left_Pa'), ('riser', 'F3_junction_right_Pa', 'F3_out_Pa')):
        I = L[:, c[f'I3_{sg}_kg_m_s']]
        inert = np.gradient(I, t)
        terms = dict(inertia=inert, gravity=L[:, c[f'S_grav_{sg}_Pa']], friction=L[:, c[f'S_fric_{sg}_Pa']],
                     net_flux=L[:, c[fl]] - L[:, c[fr]], residual=L[:, c[f'R3_{sg}_Pa']])
        k = (t >= a) & (t <= b)
        seg[sg] = {n_: dict(mean=float(v[k].mean()), rms_fluct=float(np.std(v[k])), min=float(v[k].min()), max=float(v[k].max()))
                   for n_, v in terms.items()}
        seg[sg]['closure_max_abs_Pa'] = float(np.abs(inert[k] - (terms['net_flux'][k] + terms['gravity'][k] + terms['friction'][k])).max())
        seg[sg]['_series'] = (t, terms)
    # convective part of the riser net flux from the field snapshots
    F, hf = rd(d, 'fields.csv', ['time_s', 's_m', 'alpha', 'ul_m_s', 'ug_m_s', 'rhol_kg_m3', 'rhog_kg_m3', 'p_Pa', 'theta_rad'])
    F = F[(F[:, 0] >= a) & (F[:, 0] <= b)]
    ts = np.unique(F[:, 0]); conv_b, conv_t, dp = [], [], []
    for tt in ts:
        X = F[F[:, 0] == tt]
        ri = np.where(X[:, 8] > 0)[0]                       # riser cells (theta > 0)
        cv = X[:, 5] * (1 - X[:, 2]) * X[:, 3] ** 2 + X[:, 6] * X[:, 2] * X[:, 4] ** 2
        conv_b.append(cv[ri[0]]); conv_t.append(cv[ri[-1]]); dp.append(X[ri[0], 7] - X[ri[-1], 7])
    conv_b, conv_t, dp = map(np.array, (conv_b, conv_t, dp))
    seg['riser']['convective_net_cells'] = dict(mean=float((conv_b - conv_t).mean()), rms_fluct=float(np.std(conv_b - conv_t)),
                                               min=float((conv_b - conv_t).min()), max=float((conv_b - conv_t).max()))
    seg['riser']['pressure_diff_cells'] = dict(mean=float(dp.mean()), rms_fluct=float(np.std(dp)), min=float(dp.min()), max=float(dp.max()))
    seg['riser']['_conv'] = (ts, conv_b - conv_t)
    out['segments'] = seg
    return out


def main():
    oj, png, ncyc = sys.argv[1], sys.argv[2], int(sys.argv[3])
    res = {}
    runs = [a.split('=', 1) for a in sys.argv[4:]]
    fig, axs = plt.subplots(len(runs), 2, figsize=(12, 2.9 * len(runs)), squeeze=False, gridspec_kw={'width_ratios': [1, 1]})
    for i, (lab, d) in enumerate(runs):
        r = audit(d, ncyc); res[lab] = r
        t, terms = r['segments']['riser']['_series']; a, b = r['t0'], r['t1']
        k = (t >= a) & (t <= b)
        big = (('gravity', 'gravidade', PAL[1]), ('net_flux', 'fluxo líquido nas faces (p + convectivo)', PAL[3]))
        small = (('inertia', 'inércia d(I₃)/dt', PAL[0]), ('friction', 'atrito', PAL[2]))
        for n_, nm, col in big:
            axs[i, 0].plot(t[k] - a, terms[n_][k] / 1e3, lw=1.6, color=col, label=nm)
        for n_, nm, col in small:
            axs[i, 1].plot(t[k] - a, terms[n_][k] / 1e3, lw=1.0, color=col, label=nm)
        ts, cv = r['segments']['riser']['_conv']
        axs[i, 1].plot(ts - a, cv / 1e3, lw=0, marker='o', ms=1.5, color=INK2, label='convectivo líquido (base − topo, campos)')
        axs[i, 1].set_ylim(-6, 6)
        axs[i, 0].set_title(f'{lab}: riser, {r["n_cycles"]} ciclos (T ≈ {(b - a) / max(r["n_cycles"], 1):.1f} s) — termos dominantes', fontsize=8.5, color=INK)
        axs[i, 1].set_title('termos pequenos (escala ±6 kPa; picos isolados = eventos de frente)', fontsize=8.5, color=INK)
        for ax in axs[i]:
            ax.axhline(0, color='#d6d4cf', lw=0.8, zorder=0); ax.set_ylabel('kPa')
            for sp in ('top', 'right'): ax.spines[sp].set_visible(False)
            ax.grid(True, axis='y', color='#eeece8', lw=0.6)
        if i == 0:
            for ax in axs[i]: ax.legend(frameon=False, fontsize=7, ncol=2, loc='upper center', bbox_to_anchor=(0.5, 1.45))
    for ax in axs[-1]: ax.set_xlabel('t − t₀ (s), t₀ = mínimo de P_b')
    fig.tight_layout(); fig.savefig(png, dpi=140)
    for r in res.values():
        for sg in r['segments'].values():
            sg.pop('_series', None); sg.pop('_conv', None)
    json.dump(res, open(oj, 'w'), indent=1)
    for lab, r in res.items():
        print(f"== {lab} window {r['t0']:.1f}-{r['t1']:.1f} s, {r['n_cycles']} cycles, T_fft {r['T_fft']:.2f}")
        for sg, v in r['segments'].items():
            line = ' | '.join(f"{n_} {v[n_]['mean'] / 1e3:+.2f}±{v[n_]['rms_fluct'] / 1e3:.2f} [{v[n_]['min'] / 1e3:+.1f},{v[n_]['max'] / 1e3:+.1f}]"
                              for n_ in ('inertia', 'gravity', 'friction', 'net_flux', 'convective_net_cells', 'pressure_diff_cells') if n_ in v)
            print(f"  {sg}: {line} kPa | closure {v['closure_max_abs_Pa']:.2e} Pa, max|R3| {max(abs(v['residual']['min']), abs(v['residual']['max'])):.2e} Pa")


if __name__ == '__main__':
    main()
