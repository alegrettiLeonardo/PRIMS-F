"""Round 17: sub-cell liquid front of the pipeline (junction_front='SUBCELL').

usage: subcell_front_analysis.py OUT.json OUT.png RUNS_DIR [REF=RUN_DIR] LABEL=RUN_ID ...

For every run (front.csv, monitor.csv):
  * events (formation, crossings, disappearance) and the conservative remap of each crossing;
  * front position x(t) from the cell averages against two independent integrals:
      - Rankine-Hugoniot:  x(t0) - int s dt,  s = u_g of the stratified part of the front cell;
      - liquid balance of Balino, Burr & Nemoto (2010) for the pipeline (incompressible, constant
        stratified void fraction alpha_S):  alpha_S rho_l A dx/dt = mdot_l,in - mdot_l,junction;
  * Rankine-Hugoniot residuals of the reconstructed pair (phase masses: round-off; momentum: the
    dynamic pressure jump not carried by the single-pressure reconstruction), Lax margin;
  * gas flux through the junction face while the front exists (must be exactly zero);
  * mass balance of the run (monitor.csv), riser-base void fraction at the end.
REF: run with the front at the face (AT_FACE), for the base pressure of the common interval.
"""
import sys, csv, json, os

AREA = 3.141592653589793 * 0.05254 ** 2 / 4
RHOL = 997.05
COL = ['#2a78d6', '#eb6834', '#1baf8f', '#eda200', '#e87ba9', '#4b3fb8']
INK = '#52514e'


def rd(path):
    with open(path) as f:
        r = csv.reader(f); h = [c.strip() for c in next(r)]
        rows = []
        for l in r:
            try:
                rows.append([float(x) for x in l[:len(h)]])
            except ValueError:
                pass
    return h, rows


def col(h, rows, name):
    k = h.index(name); return [r[k] for r in rows]


def interp(t, tt, yy):
    import bisect
    k = bisect.bisect_left(tt, t)
    if k <= 0: return yy[0]
    if k >= len(tt): return yy[-1]
    w = (t - tt[k - 1]) / (tt[k] - tt[k - 1]) if tt[k] > tt[k - 1] else 0.0
    return yy[k - 1] + w * (yy[k] - yy[k - 1])


def analyse(rdir):
    h, F = rd(os.path.join(rdir, 'front.csv'))
    g = lambda n: col(h, F, n)
    t, ev, k, phi, x, s, aS, lax = g('time_s'), g('event'), g('front_cell_from_junction'), g('phi'), g('front_position_m'), g('front_speed_m_s'), g('alpha_S'), g('lax_margin_m_s')
    rhl, rhg, rhm = g('rh_liquid_kg_m2_s'), g('rh_gas_kg_m2_s'), g('rh_momentum_Pa')
    rm = [g('remap_liquid'), g('remap_gas'), g('remap_momentum')]
    cfgc = g('configuration')
    hm, M = rd(os.path.join(rdir, 'monitor.csv'))
    tm = col(hm, M, 'time_s')
    mli, mlb, mgb = col(hm, M, 'mdot_l_in_kg_s'), col(hm, M, 'mdot_l_base_kg_s'), col(hm, M, 'mdot_g_base_kg_s')
    pb = col(hm, M, 'p_riser_base_Pa'); arb = col(hm, M, 'alpha_riser_base')
    bl, bg = col(hm, M, 'balance_l_kg'), col(hm, M, 'balance_g_kg')
    on = [i for i in range(len(t)) if k[i] > 0]
    out = {'steps_with_front': len(on), 'events': []}
    names = {1: 'formation', 2: 'crossing_upstream', 3: 'crossing_downstream', 4: 'disappearance'}
    for i in range(len(t)):
        if ev[i] > 0:
            out['events'].append({'event': names[int(ev[i])], 'time_s': t[i], 'cell_from_junction': int(k[i]), 'phi_after': phi[i],
                                  'position_m': x[i], 'remap_nondim': [rm[0][i], rm[1][i], rm[2][i]]})
    series = {'t': [], 'x': [], 'x_rh': [], 'x_bal': [], 's': []}
    if on:
        # skip the start-up of a fixture (momentum of the initial state not that of a tracked front)
        i0 = on[0]
        xr = x[i0]; xb = x[i0]
        for j, i in enumerate(on):
            if j > 0:
                ip = on[j - 1]
                if i == ip + 1:
                    dt = t[i] - t[ip]
                    xr -= s[i] * dt          # implicit step: speed of the new state
                    q = (interp(t[i], tm, mli) - interp(t[i], tm, mlb)) / (RHOL * AREA * aS[i])
                    xb += q * dt
                else:
                    xr = x[i]; xb = x[i]
            series['t'].append(t[i]); series['x'].append(x[i]); series['x_rh'].append(xr); series['x_bal'].append(xb); series['s'].append(s[i])
        out['front'] = {'t_first_s': t[on[0]], 't_last_s': t[on[-1]], 'x_max_m': max(x[i] for i in on), 'x_last_m': x[on[-1]],
                        'x_rh_last_m': series['x_rh'][-1], 'x_balance_last_m': series['x_bal'][-1],
                        'max_abs_x_minus_x_rh_m': max(abs(a - b) for a, b in zip(series['x'], series['x_rh'])),
                        'max_abs_x_minus_x_balance_m': max(abs(a - b) for a, b in zip(series['x'], series['x_bal'])),
                        'speed_min_m_s': min(s[i] for i in on), 'speed_max_m_s': max(s[i] for i in on),
                        'alpha_S_min': min(aS[i] for i in on), 'alpha_S_max': max(aS[i] for i in on),
                        'lax_margin_min_m_s': min(lax[i] for i in on), 'lax_violations': sum(1 for i in on if not lax[i] > 0),
                        'rh_liquid_max_abs_kg_m2_s': max(abs(rhl[i]) for i in on), 'rh_gas_max_abs_kg_m2_s': max(abs(rhg[i]) for i in on),
                        'rh_momentum_max_abs_Pa': max(abs(rhm[i]) for i in on)}
        # gas through the junction face while the front exists
        tf0, tf1 = t[on[0]], t[on[-1]]
        gj = [abs(mgb[i]) for i in range(len(tm)) if tf0 < tm[i] <= tf1 and interp(tm[i], t, k) > 0.5]
        out['junction_gas_flux_max_abs_kg_s_with_front'] = max(gj) if gj else None
        out['junction_gas_flux_samples'] = len(gj)
    out['mass_balance_max_abs_kg'] = {'liquid': max(abs(v) for v in bl), 'gas': max(abs(v) for v in bg)}
    out['time_end_s'] = tm[-1]; out['alpha_riser_base_end'] = arb[-1]
    out['configuration_end'] = cfgc[-1] if cfgc else None
    st = {}
    for l in open(os.path.join(rdir, 'run_status.txt')):
        if '=' in l:
            a, b = l.split('=', 1); st[a.strip()] = b.strip()
    out['status'] = {q: st.get(q) for q in ['termination_reason', 'reached_time_s', 'accepted_steps', 'rejected_steps', 'front_formed',
                                             'front_crossings_upstream', 'front_crossings_downstream', 'front_vanished', 'front_lax_violations',
                                             'front_max_position_m']}
    return out, series, (tm, pb, arb)


def main():
    outj, png, runs = sys.argv[1:4]
    ref = None; items = []
    for a in sys.argv[4:]:
        lab, rid = a.split('=', 1)
        if lab == 'REF': ref = rid
        else: items.append((lab, rid))
    res = {}; ser = {}; mon = {}
    for lab, rid in items:
        res[lab], ser[lab], mon[lab] = analyse(os.path.join(runs, rid)); res[lab]['run'] = rid
    if ref:
        hm, M = rd(os.path.join(ref, 'monitor.csv'))
        tr, pr = col(hm, M, 'time_s'), col(hm, M, 'p_riser_base_Pa')
        lab = items[0][0]; tm, pb, _ = mon[lab]
        ev = [e for e in res[lab]['events'] if e['event'] == 'formation']
        if ev:
            t0 = ev[0]['time_s']; d = [abs(interp(tt, tm, pb) - p) for tt, p in zip(tr, pr) if t0 <= tt <= tr[-1]]
            res[lab]['reference_at_face'] = {'run': ref, 'reference_end_s': tr[-1], 'max_abs_base_pressure_difference_Pa': max(d) if d else None,
                                             'samples': len(d)}
    json.dump(res, open(outj, 'w'), indent=1)
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    n = len(items); fig, ax = plt.subplots(1, n, figsize=(4.6 * n, 3.9), squeeze=False)
    for j, (lab, rid) in enumerate(items):
        a = ax[0][j]; q = ser[lab]
        a.plot(q['t'], q['x'], color=COL[0], lw=2, label='posição pela média da célula (φ)')
        a.plot(q['t'], q['x_rh'], color=COL[1], lw=1.4, ls='--', label='x₀ − ∫ s dt (Rankine–Hugoniot)')
        a.plot(q['t'], q['x_bal'], color=COL[2], lw=1.4, ls=':', label='balanço de líquido (Baliño 2010)')
        for e in res[lab]['events']:
            a.axvline(e['time_s'], color=INK, lw=0.8, alpha=0.5)
            a.text(e['time_s'], a.get_ylim()[1], {'formation': 'formação', 'crossing_upstream': 'cruza ↑', 'crossing_downstream': 'cruza ↓',
                                                  'disappearance': 'some'}[e['event']], rotation=90, va='top', ha='right', fontsize=7, color=INK)
        a.set_title(lab, fontsize=10, loc='left'); a.set_xlabel('tempo (s)')
        if j == 0: a.set_ylabel('distância da frente à junção (m)')
        a.grid(color='#d9d8d4', lw=0.5); a.spines['top'].set_visible(False); a.spines['right'].set_visible(False)
        a.axhline(1.1254901960784, color='#b5b4b0', lw=0.6); a.axhline(2 * 1.1254901960784, color='#b5b4b0', lw=0.6)
        if j == 0: a.legend(fontsize=7, frameon=False, loc='best')
    fig.tight_layout(); fig.savefig(png, dpi=130)
    for lab, _ in items:
        r = res[lab]; f = r.get('front', {})
        print('%-10s end=%s t=%.3f x_max=%.3f dx_rh=%.3g dx_bal=%.3g lax_min=%.3f rh(l,g,m)=%.1e %.1e %.1f Pa junc_gas=%s bal=%.1e/%.1e ev=%d' % (
            lab, r['status']['termination_reason'], r['time_end_s'], f.get('x_max_m', 0), f.get('max_abs_x_minus_x_rh_m', 0), f.get('max_abs_x_minus_x_balance_m', 0),
            f.get('lax_margin_min_m_s', 0), f.get('rh_liquid_max_abs_kg_m2_s', 0), f.get('rh_gas_max_abs_kg_m2_s', 0), f.get('rh_momentum_max_abs_Pa', 0),
            r.get('junction_gas_flux_max_abs_kg_s_with_front'), r['mass_balance_max_abs_kg']['liquid'], r['mass_balance_max_abs_kg']['gas'], len(r['events'])))


main()
