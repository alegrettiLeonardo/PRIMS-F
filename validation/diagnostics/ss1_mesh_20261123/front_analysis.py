#!/usr/bin/env python3
"""Round 15 P1.1: is the H7 'front' of the Bendiksen runs a sub-cell accumulation front?
Usage: front_analysis.py R14_DIR OUT.json OUT.png
Uses the per-step H7 log (PRIMS_SEAL_LAX_OUT: time, s, margin, alpha(U_L1), u_g(U_L1)) of the
N51 and N101 runs and the face liquid flux of junction_transmission.csv."""
import sys, json, csv, math
q, out, png = sys.argv[1:4]
D, G, LP, BETA = 0.05254, 9.81, 57.4, math.radians(2.0)
A = math.pi * D * D / 4
RHOL, CG = 997.1, 343.0
def lax(name):
    rows = []
    for r in csv.DictReader(open('%s/p05/lax_%s.csv' % (q, name))):
        r = {k.strip(): v for k, v in r.items()}
        if int(float(r['configuration'])) == 7:
            rows.append((float(r['time_s']), float(r['front_speed_m_s']), float(r['lax_margin_m_s']), float(r['alpha_UL1']), float(r['ug_UL1_m_s'])))
    return rows
def geom(alpha):
    """Circular stratified section with gas fraction alpha: liquid height h/D and interface width."""
    lo, hi = 0.0, math.pi                      # half-angle of the GAS segment
    for _ in range(80):
        m = 0.5 * (lo + hi)
        if (m - math.sin(m) * math.cos(m)) / math.pi < alpha: lo = m
        else: hi = m
    g = 0.5 * (lo + hi)
    return 1.0 - 0.5 * (1 - math.cos(g)), D * math.sin(g), D * (math.pi - g)     # hL/D, interface width, liquid wetted perimeter
def crit(alpha, rhog):
    h, si, sl = geom(alpha)
    td = (1 - h) * math.sqrt((RHOL - rhog) * G * math.cos(BETA) * A * alpha / (rhog * si))        # Eqs.(53)-(54) / Taitel-Dukler
    printed = (1 - h) * math.sqrt((RHOL - rhog) * G * math.cos(BETA) * A * alpha / (RHOL * sl))   # Eq.(15) as printed
    return h, td, printed
res = {}
series = {}
for name, n in (('BEN_N51', 51), ('BEN_N101', 101)):
    rows = lax(name); dx = LP / n
    t0, a0 = rows[0][0], rows[0][3]
    # last H7 phase only (the one that ends in the refusal)
    k0 = 0
    for k in range(1, len(rows)):
        if rows[k][0] - rows[k - 1][0] > 1.0: k0 = k
    rows = rows[k0:]; t0, a0 = rows[0][0], rows[0][3]
    ser = []
    for (t, s, m, a, ug) in rows:
        xf = dx * (1 - a / a0)                          # liquid-filled length of the last cell if the upstream part keeps alpha_S = a0
        rhog = 2.2e5 / CG ** 2 * 1.0                    # ~ 1.87 kg/m3 near the riser base (order of magnitude; the ratio below is insensitive)
        h, td, pr = crit(a, rhog)
        ser.append(dict(t=t, dt_seal=t - t0, alpha=a, s=s, ug=ug, margin=m, x_front=xf, fill=1 - a / a0, s_physical=s * a / a0,
                        hL_D=h, ug_crit_TD=td, ug_crit_eq15_printed=pr, ratio_TD=abs(ug) / td))
    series[name] = ser
    first = next((x for x in ser if x['ratio_TD'] > 1), None)
    res[name] = dict(dx=dx, seal_time=t0, alpha_at_seal=a0, end=ser[-1], first_step_beyond_TD_criterion=first, n_steps=len(ser))
# same instants after the seal: front position N51 vs N101
cmp_ = []
for x in series['BEN_N101'][::max(1, len(series['BEN_N101']) // 8)] + [series['BEN_N101'][-1]]:
    y = min(series['BEN_N51'], key=lambda z: abs(z['dt_seal'] - x['dt_seal']))
    cmp_.append(dict(dt_seal=x['dt_seal'], x_front_N101=x['x_front'], x_front_N51=y['x_front'], s_phys_N101=x['s_physical'], s_phys_N51=y['s_physical'],
                     s_N101=x['s'], s_N51=y['s']))
res['same_time_after_seal'] = cmp_
# liquid balance of the last pipe cell from the face flux (N51)
try:
    jt = list(csv.DictReader(open('%s/runs/LAX_BEN_N51/junction_transmission.csv' % q)))
    keys = [k for k in jt[0].keys()]
    res['junction_transmission_columns'] = keys[:14]
except Exception as e:      # noqa
    res['junction_transmission_columns'] = str(e)
json.dump(res, open(out, 'w'), indent=1)
for k in ('BEN_N51', 'BEN_N101'):
    e = res[k]['end']; f = res[k]['first_step_beyond_TD_criterion']
    print(k, 'dx=%.4f seal=%.2f a0=%.4f | end: t=%.3f alpha=%.4f s=%.3f s_phys=%.3f x_front=%.3f fill=%.3f |ug|/crit_TD=%.1f crit_TD=%.3f crit15=%.3f' % (
        res[k]['dx'], res[k]['seal_time'], res[k]['alpha_at_seal'], e['t'], e['alpha'], e['s'], e['s_physical'], e['x_front'], e['fill'], e['ratio_TD'], e['ug_crit_TD'], e['ug_crit_eq15_printed']))
    if f: print('   first beyond TD criterion: dt_seal=%.3f alpha=%.4f ug=%.3f crit=%.3f fill=%.3f' % (f['dt_seal'], f['alpha'], f['ug'], f['ug_crit_TD'], f['fill']))
for c in cmp_: print({k: round(v, 4) for k, v in c.items()})
print(res['junction_transmission_columns'])
try:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig, ax = plt.subplots(1, 3, figsize=(13, 3.8))
    for name, col in (('BEN_N51', '#2a78d6'), ('BEN_N101', '#eb6834')):
        s = series[name]; lab = name.replace('BEN_', '') + ' (Δs = %.3f m)' % res[name]['dx']
        ax[0].plot([x['dt_seal'] for x in s], [x['x_front'] for x in s], color=col, lw=2, label=lab)
        ax[1].plot([x['dt_seal'] for x in s], [-x['s'] for x in s], color=col, lw=2, label=lab + ': −s do solver')
        ax[1].plot([x['dt_seal'] for x in s], [-x['s_physical'] for x in s], color=col, lw=2, ls='--', label='−s·α/α_S (balanço)')
        ax[2].semilogy([x['dt_seal'] for x in s], [max(x['ratio_TD'], 1e-3) for x in s], color=col, lw=2, label=lab)
    ax[2].axhline(1, color='#52514e', lw=1, ls='--'); ax[2].text(0.1, 1.15, 'limite da Eq. (15)/(53)', fontsize=8, color='#52514e')
    ax[0].set_ylabel('comprimento alagado da última célula (m)'); ax[1].set_ylabel('velocidade da frente (m/s)'); ax[2].set_ylabel('|u_g| / u_g crítico')
    for b in ax: b.set_xlabel('tempo depois do selo (s)'); b.grid(alpha=.25); b.legend(fontsize=7, frameon=False)
    fig.suptitle('Riser Bendiksen: a "frente" H7 é o alagamento da última célula do oleoduto', fontsize=10)
    fig.tight_layout(); fig.savefig(png, dpi=130)
except Exception as e:      # noqa
    print('plot skipped', e)
