"""Round 19: qualification of the SS1 limit cycle and of its temporal / spatial refinement.

usage: r19_cycle_qualification.py OUT_DIR RUNS_DIR LABEL=RUN_ID:N:DTMAX ...

Per run (front.csv, riser_front.csv, conservation.csv, boundary_conditions.csv, monitor.csv,
fields.csv, run_status.txt):
  * cycles delimited by consecutive formations of the liquid seal (front.csv event 1);
  * per cycle: period T_k, pressure amplitude (inlet face, per step; end of the pipe and riser
    base, monitor samples), largest liquid penetration x_max, and the four stages
        formation    seal            -> riser liquid inventory reaches 99.5 % of its cycle range
        production   riser full      -> the pipe front reaches the junction (event 4)
        penetration  gas enters      -> the tracked gas head leaves the riser top
        blowdown     head at the top -> next seal
  * Poincare return at the seal: X = (Ml_pipe, Mg_pipe, Ml_riser, Mg_riser, p_in) at the accepted
    step of the seal; d_k = max_i |X_i(k+1) - X_i(k)| / (range of X_i over the run);
  * extremes of the riser fields (largest void fraction, largest Froude number of the mixture).

Criteria fixed BEFORE the campaign was analysed (report section P1.3):
  cycle k is ESTABLISHED when, against cycle k-1,
      |T_k - T_{k-1}| <= 0.5 % T_k,  |dp_k - dp_{k-1}| <= 0.5 % dp_k,
      |x_k - x_{k-1}| <= 1 % x_k  and  d_k <= 5e-3;
  a limit cycle is QUALIFIED with at least 5 consecutive established cycles at the end of the run.
Refinement: observed order from three levels only if the differences are monotone and the order
is between 0.5 and 2.5; otherwise no extrapolation and no GCI is reported.
Nothing is fitted. References (Balino, Burr & Nemoto 2010, Table 3, case 2) are only reported.
"""
import re, sys, csv, json, os, math

COL = ['#2a78d6', '#eb6834', '#1baf8f', '#eda200', '#e87ba9', '#4b3fb8']
INK = '#52514e'
REF = {'period_experiment_s': 85.6, 'period_model_BBN2010_s': 80.4, 'amplitude_experiment_bar': 0.51,
       'amplitude_model_BBN2010_bar': 0.22, 'x_max_model_BBN2010_m': 2.92}
TOL = {'period': 5e-3, 'amplitude': 5e-3, 'x_max': 1e-2, 'poincare': 5e-3, 'min_established': 5}
G, D = 9.81, 0.05254


_E3 = re.compile('(?<=[0-9])([+-][0-9]{3})[ ]*$')


def num(x):
    """float of a Fortran field; three-digit exponents are printed without the letter (1.0-100)"""
    try:
        return float(x)
    except ValueError:
        return float(_E3.sub(lambda m: 'E' + m.group(1), x.strip()))


def rd(path, cols=None):
    with open(path) as f:
        r = csv.reader(f); h = [c.strip() for c in next(r)]
        idx = [h.index(c) for c in cols] if cols else list(range(len(h)))
        out = [[] for _ in idx]
        for l in r:
            try:
                v = [num(l[i]) for i in idx]
            except (ValueError, IndexError):
                continue
            for a, b in zip(out, v):
                a.append(b)
    return out


def status(rdir):
    st = {}
    p = os.path.join(rdir, 'run_status.txt')
    if os.path.isfile(p):
        for l in open(p):
            if '=' in l:
                a, b = l.split('=', 1); st[a.strip()] = b.strip()
    return st


def first(seq, cond):
    for i, v in enumerate(seq):
        if cond(v):
            return i
    return None


def analyse(rdir):
    t, ev, x = rd(os.path.join(rdir, 'front.csv'), ['time_s', 'event', 'front_position_m'])
    seal = [t[i] for i in range(len(t)) if ev[i] == 1]
    pen = [t[i] for i in range(len(t)) if ev[i] == 4]
    tc, mlp, mgp, mlr, mgr, mgo, mlo, bl, bg = rd(os.path.join(rdir, 'conservation.csv'),
        ['time_s', 'Ml_pipe_kg', 'Mg_pipe_kg', 'Ml_riser_kg', 'Mg_riser_kg', 'mdot_g_out_kg_s', 'mdot_l_out_kg_s', 'balance_l_kg', 'balance_g_kg'])
    tb, pin = rd(os.path.join(rdir, 'boundary_conditions.csv'), ['time_s', 'p_in_face_Pa'])
    tm, pp, pb = rd(os.path.join(rdir, 'monitor.csv'), ['time_s', 'p_pipe_end_Pa', 'p_riser_base_Pa'])
    head_out = []
    rf = os.path.join(rdir, 'riser_front.csv')
    if os.path.isfile(rf):
        th, hc = rd(rf, ['time_s', 'head_cell_from_junction'])
        for i in range(1, len(th)):
            if hc[i] == 0 and hc[i - 1] > 0:
                head_out.append(th[i])
    X = {'Ml_pipe_kg': mlp, 'Mg_pipe_kg': mgp, 'Ml_riser_kg': mlr, 'Mg_riser_kg': mgr}
    rng = {k: (max(v) - min(v)) or 1.0 for k, v in X.items()}
    prng = (max(pin) - min(pin)) or 1.0

    def at(tt, ts, vs):
        i = first(ts, lambda q: q >= tt - 1e-9)
        return vs[i if i is not None else -1]
    cyc = []
    for k in range(len(seal) - 1):
        a, b = seal[k], seal[k + 1]
        ia = first(tc, lambda q: q >= a - 1e-9); ib = first(tc, lambda q: q >= b - 1e-9)
        xs = [x[i] for i in range(len(t)) if a <= t[i] < b]
        pins = [pin[i] for i in range(len(tb)) if a <= tb[i] < b]
        ps = [pp[i] for i in range(len(tm)) if a <= tm[i] < b]
        bs = [pb[i] for i in range(len(tm)) if a <= tm[i] < b]
        v = [q for q in pen if a < q < b]
        ho = [q for q in head_out if v and v[0] < q < b]
        seg = mlr[ia:ib]
        lo, hi = min(seg), max(seg)
        jf = first(seg, lambda q: q >= lo + 0.995 * (hi - lo))
        t_full = tc[ia + jf] if jf is not None else None
        c = {'t_seal_s': a, 'period_s': b - a, 'x_max_m': max(xs) if xs else None,
             'p_in_amplitude_bar': (max(pins) - min(pins)) / 1e5, 'p_in_max_bar': max(pins) / 1e5, 'p_in_min_bar': min(pins) / 1e5,
             'p_pipe_end_amplitude_bar': (max(ps) - min(ps)) / 1e5, 'p_riser_base_amplitude_bar': (max(bs) - min(bs)) / 1e5,
             'mdot_g_out_max_kg_s': max(mgo[ia:ib]), 'mdot_l_out_max_kg_s': max(mlo[ia:ib]),
             't_riser_full_s': t_full, 't_penetration_s': v[0] if v else None, 't_head_out_s': ho[0] if ho else None}
        if t_full is not None and v:
            c['stage_formation_s'] = t_full - a; c['stage_production_s'] = v[0] - t_full
            if ho:
                c['stage_penetration_s'] = ho[0] - v[0]; c['stage_blowdown_s'] = b - ho[0]
            else:
                c['stage_penetration_plus_blowdown_s'] = b - v[0]
        d = 0.0
        for kx, vx in X.items():
            d = max(d, abs(at(b, tc, vx) - at(a, tc, vx)) / rng[kx])
        d = max(d, abs(at(b, tb, pin) - at(a, tb, pin)) / prng)
        c['poincare_return'] = d
        cyc.append(c)
    for k, c in enumerate(cyc):
        c['established'] = False
        if k == 0:
            continue
        p = cyc[k - 1]
        ok = abs(c['period_s'] - p['period_s']) <= TOL['period'] * c['period_s']
        ok = ok and abs(c['p_in_amplitude_bar'] - p['p_in_amplitude_bar']) <= TOL['amplitude'] * c['p_in_amplitude_bar']
        ok = ok and c['x_max_m'] is not None and p['x_max_m'] is not None and abs(c['x_max_m'] - p['x_max_m']) <= TOL['x_max'] * c['x_max_m']
        ok = ok and c['poincare_return'] <= TOL['poincare']
        c['established'] = bool(ok)
    n_est = 0
    for c in reversed(cyc):
        if c['established']:
            n_est += 1
        else:
            break
    best = cur = 0
    for c in cyc:
        cur = cur + 1 if c['established'] else 0
        best = max(best, cur)
    out = {'seals': len(seal), 'penetrations': len(pen), 'head_exits': len(head_out), 'complete_cycles': len(cyc),
           'established_cycles_at_end': n_est, 'longest_run_of_established_cycles': best,
           'limit_cycle_qualified': n_est >= TOL['min_established'], 'cycles': cyc,
           'time_end_s': tc[-1], 'mass_balance_max_abs_kg': {'liquid': max(abs(q) for q in bl), 'gas': max(abs(q) for q in bg)}}
    use = cyc[-n_est:] if n_est else (cyc[-1:] if cyc else [])
    out['summary_basis'] = 'established cycles' if n_est else ('last cycle (none established)' if cyc else 'no complete cycle')
    summ = {}
    for q in ['period_s', 'x_max_m', 'p_in_amplitude_bar', 'p_pipe_end_amplitude_bar', 'p_riser_base_amplitude_bar', 'stage_formation_s',
              'stage_production_s', 'stage_penetration_s', 'stage_blowdown_s', 'mdot_g_out_max_kg_s', 'poincare_return']:
        vals = [c[q] for c in use if c.get(q) is not None]
        if vals:
            summ[q] = {'mean': sum(vals) / len(vals), 'min': min(vals), 'max': max(vals), 'n': len(vals)}
    out['summary'] = summ
    # riser field extremes (snapshots)
    fp = os.path.join(rdir, 'fields.csv')
    if os.path.isfile(fp):
        tf, s, thv, al, ul, ug = rd(fp, ['time_s', 's_m', 'theta_rad', 'alpha', 'ul_m_s', 'ug_m_s'])
        amax = frmax = 0.0; a_at = fr_at = None; ds = {}
        for i in range(len(tf)):
            if thv[i] > 0:
                fr = abs((1 - al[i]) * ul[i] + al[i] * ug[i]) / math.sqrt(G * D)
                if al[i] > amax:
                    amax, a_at = al[i], (tf[i], s[i], thv[i])
                if fr > frmax:
                    frmax, fr_at = fr, (tf[i], s[i], thv[i], al[i])
        s0 = [s[i] for i in range(len(tf)) if tf[i] == tf[0]]
        th0 = [thv[i] for i in range(len(tf)) if tf[i] == tf[0]]
        npipe = sum(1 for q in th0 if q < 0)
        out['mesh'] = {'cells_pipe': npipe, 'cells_riser': len(s0) - npipe,
                       'ds_pipe_m': (s0[1] - s0[0]) if npipe > 1 else None,
                       'ds_riser_m': (s0[-1] - s0[-2]) if len(s0) - npipe > 1 else None}
        out['riser_extremes'] = {'alpha_max': amax, 'alpha_max_at_t_s_theta': a_at, 'froude_max': frmax, 'froude_max_at_t_s_theta_alpha': fr_at,
                                 'bendiksen_froude_switch': 3.5, 'snapshots': len(set(tf))}
    st = status(rdir)
    try:
        out['dt_mean_s'] = float(st['reached_time_s']) / int(st['accepted_steps'])
    except (KeyError, ValueError, ZeroDivisionError):
        pass
    out['status'] = {q: st.get(q) for q in ['status', 'termination_reason', 'reached_time_s', 'accepted_steps', 'rejected_steps', 'wall_seconds',
        'gas_flux_limited_steps', 'gas_flux_limited_face_evaluations', 'gas_flux_limited_mass_kg', 'gas_flux_min_roe_weight',
        'newton_gas_exponential_updates', 'boundary_jacobian_forward_evaluations', 'junction_h4_expanded_solves', 'riser_head_created',
        'riser_head_crossings_up', 'riser_head_crossings_down', 'riser_head_guess_fallbacks', 'front_formed', 'front_crossings_upstream',
        'front_crossings_downstream', 'front_vanished', 'front_lax_violations', 'front_rh_momentum_max_abs_Pa', 'front_rh_liquid_max_abs_kg_m2_s',
        'conservative_remaps', 'gas_mass_min_cell_kg_m3', 'evanescent_gas_residual_max_abs_step_kg', 'evanescent_gas_residual_abs_sum_kg',
        'newton_iterations_total', 'mass_balance_max_abs_liquid_kg', 'mass_balance_max_abs_gas_kg']}
    return out, (tb, pin), (t, x)


def order3(h, f):
    """observed order from three levels h1 > h2 > h3 with (nearly) constant ratio.
    Not monotone: no order. Ratios differing by more than 2 %: no order."""
    d1, d2 = f[0] - f[1], f[1] - f[2]
    r1, r2 = h[0] / h[1], h[1] / h[2]
    if d1 == 0 or d2 == 0 or d1 * d2 <= 0:
        return {'differences': [d1, d2], 'note': 'differences not monotone: no observed order, no extrapolation, no GCI'}
    if abs(r1 - r2) > 0.02 * r2:
        return {'differences': [d1, d2], 'note': 'refinement ratios %.3f and %.3f differ: no observed order' % (r1, r2)}
    r = 0.5 * (r1 + r2)
    p = math.log(abs(d1 / d2)) / math.log(r)
    res = {'observed_order': p, 'differences': [d1, d2], 'refinement_ratio': r}
    if 0.5 <= p <= 2.5:
        ext = f[2] - d2 / (r ** p - 1)
        res['richardson_extrapolation'] = ext
        res['gci_fine_percent'] = 1.25 * abs(d2 / f[2]) / (r ** p - 1) * 100
    else:
        res['note'] = 'order outside [0.5, 2.5]: no extrapolation, no GCI'
    return res


def main():
    outd, runs = sys.argv[1:3]
    os.makedirs(outd, exist_ok=True)
    items = []
    for a in sys.argv[3:]:
        lab, rest = a.split('=', 1); rid, n, dt = rest.split(':'); items.append((lab, rid, int(n), float(dt)))
    res = {}; ser = {}
    for lab, rid, n, dt in items:
        rdir = os.path.join(runs, rid)
        if not os.path.isfile(os.path.join(rdir, 'front.csv')):
            res[lab] = {'run': rid, 'N': n, 'dt_max_s': dt, 'missing': True}; continue
        res[lab], mon, fr = analyse(rdir); res[lab].update(run=rid, N=n, dt_max_s=dt); ser[lab] = (mon, fr)
    # refinement tables
    ref = {'temporal': {}, 'spatial': {}}
    for q in ['period_s', 'p_in_amplitude_bar', 'x_max_m', 'stage_formation_s', 'stage_production_s', 'stage_penetration_s', 'stage_blowdown_s']:
        for n in sorted({i[2] for i in items}):
            lv = sorted([(i[3], res[i[0]]['summary'][q]['mean']) for i in items if i[2] == n and not res[i[0]].get('missing') and q in res[i[0]].get('summary', {})], reverse=True)
            if len(lv) >= 2:
                e = {'dt_max_s': [a for a, _ in lv], 'values': [b for _, b in lv],
                     'dt_mean_s': [res[i[0]].get('dt_mean_s') for a, _ in lv for i in items if i[2] == n and i[3] == a and not res[i[0]].get('missing')]}
                if len(lv) >= 3:
                    e['three_level'] = order3([a for a, _ in lv[-3:]], [b for _, b in lv[-3:]])
                ref['temporal'].setdefault(q, {})['N%d' % n] = e
        for dt in sorted({i[3] for i in items}):
            lv = sorted([(i[2], res[i[0]]['summary'][q]['mean']) for i in items if i[3] == dt and not res[i[0]].get('missing') and q in res[i[0]].get('summary', {})])
            if len(lv) >= 2:
                e = {'N': [a for a, _ in lv], 'values': [b for _, b in lv]}
                if len(lv) >= 3:
                    e['three_level_finest'] = order3([1.0 / a for a, _ in lv[-3:]], [b for _, b in lv[-3:]])
                ref['spatial'].setdefault(q, {})['dt%g' % dt] = e
    json.dump({'criteria': TOL, 'reference': REF, 'runs': res, 'refinement': ref}, open(os.path.join(outd, 'cycle_qualification.json'), 'w'), indent=1)
    with open(os.path.join(outd, 'cycles.csv'), 'w') as f:
        keys = ['t_seal_s', 'period_s', 'x_max_m', 'p_in_amplitude_bar', 'p_pipe_end_amplitude_bar', 'p_riser_base_amplitude_bar', 'stage_formation_s',
                'stage_production_s', 'stage_penetration_s', 'stage_blowdown_s', 'mdot_g_out_max_kg_s', 'poincare_return', 'established']
        f.write('label,run,N,dt_max_s,cycle,' + ','.join(keys) + '\n')
        for lab, rid, n, dt in items:
            for k, c in enumerate(res[lab].get('cycles', [])):
                f.write('%s,%s,%d,%g,%d,' % (lab, rid, n, dt, k + 1) + ','.join('' if c.get(q) is None else (str(int(c[q])) if q == 'established' else '%.9g' % c[q]) for q in keys) + '\n')
    for lab, rid, n, dt in items:
        r = res[lab]
        if r.get('missing'):
            print('%-18s MISSING' % lab); continue
        s = r['summary']; g = lambda q: ('%.3f' % s[q]['mean']) if q in s else '-'
        print('%-18s %s t=%.1f dtm=%.4f cycles=%d est=%d %s T=%s dPin=%s xmax=%s form=%s prod=%s pen=%s blow=%s amax=%.3f Frmax=%.2f rej=%s lim=%s fb=%s' % (
            lab, r['status']['termination_reason'], r['time_end_s'], r.get('dt_mean_s', float('nan')), r['complete_cycles'], r['established_cycles_at_end'],
            'QUALIFIED' if r['limit_cycle_qualified'] else 'not-qualified', g('period_s'), g('p_in_amplitude_bar'), g('x_max_m'), g('stage_formation_s'),
            g('stage_production_s'), g('stage_penetration_s'), g('stage_blowdown_s'), r.get('riser_extremes', {}).get('alpha_max', float('nan')),
            r.get('riser_extremes', {}).get('froude_max', float('nan')), r['status']['rejected_steps'], r['status']['gas_flux_limited_steps'],
            r['status']['riser_head_guess_fallbacks']))
        print('    T_k:', ' '.join('%.3f%s' % (c['period_s'], '*' if c['established'] else '') for c in r['cycles']),
              '| d_k:', ' '.join('%.1e' % c['poincare_return'] for c in r['cycles']))
    try:
        import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    except Exception as e:
        print('no matplotlib:', e); return
    def style(a):
        a.grid(color='#d9d8d4', lw=0.5); a.spines['top'].set_visible(False); a.spines['right'].set_visible(False)
    ns = sorted({i[2] for i in items}); dts = sorted({i[3] for i in items}, reverse=True)
    # 1. period per cycle (convergence to the limit cycle), one panel per mesh
    fig, ax = plt.subplots(1, len(ns), figsize=(3.4 * len(ns), 3.4), sharey=True, squeeze=False)
    for j, n in enumerate(ns):
        for lab, rid, nn, dt in items:
            if nn != n or res[lab].get('missing'):
                continue
            cy = res[lab]['cycles']; c = COL[dts.index(dt) % len(COL)]
            ax[0][j].plot(range(1, len(cy) + 1), [q['period_s'] for q in cy], '-o', color=c, lw=1.4, ms=4, label='Δt máx. %g s' % dt)
        ax[0][j].set_title('N = %d' % n, fontsize=10, color=INK); ax[0][j].set_xlabel('ciclo'); style(ax[0][j])
    ax[0][0].set_ylabel('período selo a selo (s)')
    hh, ll = ax[0][0].get_legend_handles_labels(); fig.legend(hh, ll, fontsize=8, frameon=False, ncol=3, loc='upper center')
    fig.tight_layout(rect=(0, 0, 1, 0.92)); fig.savefig(os.path.join(outd, 'period_per_cycle.png'), dpi=130); plt.close(fig)
    # 2. refinement: period against dt (one line per mesh) and against 1/N (one line per dt)
    for q, yl, fn in [('period_s', 'período (s)', 'refinement_period.png'), ('p_in_amplitude_bar', 'amplitude da pressão de entrada (bar)', 'refinement_amplitude.png'),
                      ('x_max_m', 'penetração máxima de líquido (m)', 'refinement_xmax.png')]:
        fig, ax = plt.subplots(1, 2, figsize=(12.4, 3.6))
        for j, n in enumerate(ns):
            e = ref['temporal'].get(q, {}).get('N%d' % n)
            pts = [(i[3], res[i[0]]['summary'][q]['mean']) for i in items if i[2] == n and not res[i[0]].get('missing') and q in res[i[0]].get('summary', {})]
            pts.sort()
            if pts:
                ax[0].plot([a for a, _ in pts], [b for _, b in pts], '-o', color=COL[j % len(COL)], lw=1.4, ms=4, label='N = %d' % n)
        for j, dt in enumerate(dts):
            pts = sorted([(1.0 / i[2], res[i[0]]['summary'][q]['mean']) for i in items if i[3] == dt and not res[i[0]].get('missing') and q in res[i[0]].get('summary', {})])
            if pts:
                ax[1].plot([a for a, _ in pts], [b for _, b in pts], '-o', color=COL[j % len(COL)], lw=1.4, ms=4, label='Δt máx. %g s' % dt)
        ax[0].set_xlabel('Δt máximo (s)'); ax[1].set_xlabel('1/N (células por trecho)'); ax[0].set_ylabel(yl)
        from matplotlib.ticker import MaxNLocator
        for a in ax:
            style(a); a.set_xlim(left=0); a.xaxis.set_major_locator(MaxNLocator(6))
            a.legend(fontsize=8, frameon=False, loc='center left', bbox_to_anchor=(1.01, 0.5))
        fig.tight_layout(); fig.savefig(os.path.join(outd, fn), dpi=130); plt.close(fig)
    # 3. stages of the cycle (established cycles) per run
    labs = [i[0] for i in items if not res[i[0]].get('missing') and 'stage_blowdown_s' in res[i[0]].get('summary', {})]
    if labs:
        fig, a = plt.subplots(figsize=(9.6, 0.42 * len(labs) + 1.4))
        names = [('stage_formation_s', 'formação do slug'), ('stage_production_s', 'produção'), ('stage_penetration_s', 'penetração do gás'), ('stage_blowdown_s', 'blowdown')]
        left = [0.0] * len(labs)
        for j, (q, nm) in enumerate(names):
            v = [res[l]['summary'][q]['mean'] for l in labs]
            a.barh(range(len(labs)), v, left=left, color=COL[j], height=0.62, label=nm, edgecolor='white', linewidth=2)
            for i, (lv, vv) in enumerate(zip(left, v)):
                if vv > 4:
                    a.text(lv + vv / 2, i, '%.1f' % vv, ha='center', va='center', fontsize=7.5, color='white')
            left = [x0 + y0 for x0, y0 in zip(left, v)]
        a.set_yticks(range(len(labs))); a.set_yticklabels(labs, fontsize=8); a.invert_yaxis(); a.set_xlabel('duração (s)')
        a.spines['top'].set_visible(False); a.spines['right'].set_visible(False); a.grid(axis='x', color='#d9d8d4', lw=0.5)
        a.legend(fontsize=8, frameon=False, ncol=4, loc='lower center', bbox_to_anchor=(0.5, 1.0))
        fig.tight_layout(); fig.savefig(os.path.join(outd, 'cycle_stages.png'), dpi=130); plt.close(fig)


main()
