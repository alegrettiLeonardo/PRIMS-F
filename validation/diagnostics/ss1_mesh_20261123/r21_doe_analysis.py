"""Round 21: 2x2 design of experiments (time scheme x spatial reconstruction) on the SS1 limit cycle.

usage: r21_doe_analysis.py OUT_DIR RUNS_DIR TAG A_RUN B_RUN C_RUN D_RUN [LABEL=RUN ...]

Factors: t = time scheme (A, C backward Euler; B, D BDF2), h = spatial reconstruction (A, B first order
Roe; C, D MUSCL). For every response y (cycle averages, see BASIS below):
    E_t  = ((y_B - y_A) + (y_D - y_C)) / 2      main effect of the time scheme
    E_h  = ((y_C - y_A) + (y_D - y_B)) / 2      main effect of the spatial reconstruction
    E_th = ((y_D - y_C) - (y_B - y_A)) / 2      interaction
BASIS: the established cycles at the end of the run (criteria of round 19, fixed before this round:
|dT| <= 0.5 %, |d dp| <= 0.5 %, |d x_max| <= 1 %, Poincare return <= 5e-3); when a run has none, the
cycles after the first two (transient) are used and the basis is reported. Nothing is fitted.

Also reported per run: cost (wall, Newton iterations, rejected steps), BDF2 statistics (steps, start/event
restarts, positivity fallbacks with the cells and the gas masses involved), MUSCL counters, gas-flux
limiter, riser-head options (outlet TRACE evaluations, NO_LIQUID dissolutions with the gas mass of the cells
ahead, FIXED_POINT roots), the junction pressure jump and the jump of j_g implied by a common mass flux,
and the independent global balance per cycle.
"""
import csv, json, math, os, sys

import types  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
# r19_cycle_qualification.py runs main() at import (no __main__ guard): load its definitions only
_src = open(os.path.join(os.environ.get('R19_TOOLS', HERE), 'r19_cycle_qualification.py')).read()
_src = _src[:_src.rindex('\nmain()')]
cq = types.ModuleType('r19_cycle_qualification')
exec(compile(_src, 'r19_cycle_qualification.py', 'exec'), cq.__dict__)

RESP = [('period_s', 'período selo a selo (s)'), ('p_in_amplitude_bar', 'amplitude de p na entrada (bar)'),
        ('p_in_max_bar', 'p máx. na entrada (bar)'), ('x_max_m', 'penetração máx. do líquido (m)'),
        ('stage_formation_s', 'formação (s)'), ('stage_production_s', 'produção (s)'),
        ('stage_penetration_s', 'penetração (s)'), ('stage_blowdown_s', 'blowdown (s)'),
        ('mdot_g_out_max_kg_s', 'pico de gás na saída (kg/s)'), ('mdot_l_out_max_kg_s', 'pico de líquido na saída (kg/s)'),
        ('Ml_riser_max_kg', 'inventário líquido máx. no riser (kg)'), ('Ml_pipe_min_kg', 'inventário líquido mín. no oleoduto (kg)'),
        ('alpha_riser_max', 'α máx. no riser (instantâneos)'), ('froude_riser_max', 'Fr máx. da mistura no riser (instantâneos)')]


def rd(p, cols):
    return cq.rd(p, cols)


def stat(p):
    try:
        return cq.status(p)
    except OSError:
        return {}


def per_cycle_extras(rdir, cyc):
    """inventories, field extremes and global-balance residuals inside each cycle"""
    tc, mlp, mlr = rd(os.path.join(rdir, 'conservation.csv'), ['time_s', 'Ml_pipe_kg', 'Ml_riser_kg'])
    gb = os.path.join(rdir, 'global_balance.csv')
    g = rd(gb, ['time_s', 'Ml_residual_kg', 'Mg_residual_kg', 'P_residual_kg_m_s', 'P_residual_relative', 'Ml_bookkeeping_kg', 'Mg_bookkeeping_kg', 'P_bookkeeping_kg_m_s']) if os.path.isfile(gb) else None
    fp = os.path.join(rdir, 'fields.csv')
    F = rd(fp, ['time_s', 'theta_rad', 'alpha', 'ul_m_s', 'ug_m_s']) if os.path.isfile(fp) else None
    for k, c in enumerate(cyc):
        a = c['t_seal_s']; b = a + c['period_s']
        idx = [i for i in range(len(tc)) if a <= tc[i] < b]
        c['Ml_riser_max_kg'] = max(mlr[i] for i in idx) if idx else None
        c['Ml_pipe_min_kg'] = min(mlp[i] for i in idx) if idx else None
        if g:
            ig = [i for i in range(len(g[0])) if a <= g[0][i] < b]
            if ig:
                c['gb_liquid_max_abs_kg'] = max(abs(g[1][i]) for i in ig)
                c['gb_gas_max_abs_kg'] = max(abs(g[2][i]) for i in ig)
                c['gb_momentum_max_abs_kg_m_s'] = max(abs(g[3][i]) for i in ig)
                c['gb_momentum_max_relative'] = max(abs(g[4][i]) for i in ig)
                c['gb_bookkeeping_max_abs'] = [max(abs(g[5][i]) for i in ig), max(abs(g[6][i]) for i in ig), max(abs(g[7][i]) for i in ig)]
        if F:
            am = fr = None
            for i in range(len(F[0])):
                if a <= F[0][i] < b and F[1][i] > 0:
                    al = F[2][i]; f = abs((1 - al) * F[3][i] + al * F[4][i]) / math.sqrt(cq.G * cq.D)
                    am = al if am is None else max(am, al); fr = f if fr is None else max(fr, f)
            c['alpha_riser_max'] = am; c['froude_riser_max'] = fr


def head_options(rdir, cyc):
    """riser-head option activity per cycle: outlet exits, dissolutions (gas mass ahead), fixed-point roots"""
    out = {}
    rf = os.path.join(rdir, 'riser_front.csv')
    if not os.path.isfile(rf):
        return out
    with open(rf) as f:
        r = csv.reader(f); h = [q.strip() for q in next(r)]; rows = [l for l in r if len(l) == len(h)]
    ev = [int(float(l[h.index('head_event')])) for l in rows]; tt = [cq.num(l[h.index('time_s')]) for l in rows]
    out['head_event_counts'] = {str(e): ev.count(e) for e in sorted(set(ev))}
    out['head_event_codes'] = {'1': 'created at the riser base', '2': 'crossing up', '3': 'crossing down', '4': 'left through the base',
                               '5': 'left through the top (outlet)', '6': 'dissolved (NO_LIQUID: no liquid ahead)'}
    # NO_LIQUID: the cell entered holds gas at least up to the mixture level alpha_B (frac <= 0), so its gas
    # mass is >= alpha_B rho_g: a dissolution cannot be caused by round-off gas unless alpha_B itself is tiny.
    ab = [cq.num(rows[i][h.index('head_alpha_B')]) for i in range(len(rows)) if ev[i] == 6]
    pb = [cq.num(rows[i - 1][h.index('head_alpha_B')]) for i in range(len(rows)) if ev[i] == 6 and i > 0]
    out['dissolutions'] = {'count': len(ab), 'alpha_B_at_event': ab, 'alpha_B_previous_step': pb,
                           'times_s': [tt[i] for i in range(len(rows)) if ev[i] == 6],
                           'cells': [int(float(rows[i - 1][h.index('head_cell_from_junction')])) + 1 for i in range(len(rows)) if ev[i] == 6 and i > 0]}
    rr = os.path.join(rdir, 'riser_head_roots.csv')
    if os.path.isfile(rr) and os.path.getsize(rr) > 0:
        with open(rr) as f:
            r = csv.reader(f); hh = [q.strip() for q in next(r)]; R = [l for l in r if len(l) == len(hh)]
        kinds = [l[hh.index('kind')].strip() for l in R]
        out['fixed_point_rows'] = {k: kinds.count(k) for k in sorted(set(kinds))}
        out['fixed_point_steps_with_root'] = len({l[0] for l in R if l[hh.index('kind')].strip() != 'scan'})
    for c in cyc:
        a = c['t_seal_s']; b = a + c['period_s']
        evc = [ev[i] for i in range(len(tt)) if a <= tt[i] < b]
        c['head_events'] = {str(e): evc.count(e) for e in sorted(set(evc))}
    return out


def junction(rdir):
    p = os.path.join(rdir, 'junction_transmission.csv')
    if not os.path.isfile(p):
        return None
    t, pl, pr, dp, gg = rd(p, ['time_s', 'p_L_star_Pa', 'p_R_star_Pa', 'dp_RL_Pa', 'Gg_star_kg_m2_s'])
    # common mass flux G_g, isothermal ideal gas rho_g = p / C_g^2: j_gR / j_gL = p_L / p_R
    rel = [abs(pl[i] / pr[i] - 1.0) for i in range(len(t)) if pr[i] > 0 and gg[i] == gg[i]]
    adp = [abs(q) for q in dp if q == q]
    return {'samples': len(t), 'dp_RL_max_abs_Pa': max(adp) if adp else None, 'dp_RL_mean_abs_Pa': sum(adp) / len(adp) if adp else None,
            'jg_relative_jump_max': max(rel) if rel else None,
            'note': 'conservative junction: phase mass fluxes and momentum flux common; p jumps by the momentum-flux difference '
                    '(Burr Eqs. 27-29 impose continuous p, j_l, j_g)'}


def bdf2_stats(rdir):
    p = os.path.join(rdir, 'bdf2_steps.csv')
    if not os.path.isfile(p) or os.path.getsize(p) == 0:
        return None
    with open(p) as f:
        r = csv.reader(f); h = [q.strip() for q in next(r)]; R = [l for l in r if len(l) == len(h)]
    meth = [l[h.index('method')].strip() for l in R]; rea = [l[h.index('reason')].strip() for l in R]
    out = {'steps': len(R), 'methods': {m: meth.count(m) for m in sorted(set(meth))},
           'reasons': {m: rea.count(m) for m in sorted(set(rea))}}
    hp = os.path.join(rdir, 'bdf2_history.csv')
    if os.path.isfile(hp) and os.path.getsize(hp) > 0:
        with open(hp) as f:
            r = csv.reader(f); hh = [q.strip() for q in next(r)]; H = [l for l in r if len(l) == len(hh)]
        cells = [int(l[hh.index('cell')]) for l in H]; un = [cq.num(l[hh.index('U_n')]) for l in H]; um = [cq.num(l[hh.index('U_nm1')]) for l in H]
        comp = [int(l[hh.index('component')]) for l in H]
        out['history_failures'] = len(H)
        out['history_failure_cells'] = {str(c): cells.count(c) for c in sorted(set(cells))}
        out['history_failure_components'] = {str(c): comp.count(c) for c in sorted(set(comp))}
        cls = {'U_n == 0 (phase vanished)': 0, 'U_n < 1e-20 (evanescent)': 0, 'U_n >= 1e-20': 0}
        for a in un:
            if a == 0:
                cls['U_n == 0 (phase vanished)'] += 1
            elif a < 1e-20:
                cls['U_n < 1e-20 (evanescent)'] += 1
            else:
                cls['U_n >= 1e-20'] += 1
        out['history_failure_classes'] = cls
        out['history_failure_ratio_Un_over_Unm1_max'] = max((a / b) for a, b in zip(un, um) if b > 0) if any(b > 0 for b in um) else None
    return out


def analyse_run(rdir):
    res, _, _ = cq.analyse(rdir)
    per_cycle_extras(rdir, res['cycles'])
    res['head_options'] = head_options(rdir, res['cycles'])
    res['junction'] = junction(rdir)
    res['bdf2'] = bdf2_stats(rdir)
    st = stat(rdir)
    res['cost'] = {q: st.get(q) for q in ['wall_seconds', 'cpu_seconds', 'accepted_steps', 'rejected_steps', 'newton_iterations_total',
                                         'linear_solves_total', 'backtrack_trials_total', 'time_scheme', 'backward_euler_steps', 'bdf2_steps',
                                         'bdf2_be_steps', 'bdf2_event_restarts', 'bdf2_positivity_restarts', 'muscl_reconstructed_face_evaluations',
                                         'muscl_zero_slope_cells_last_assembly', 'muscl_reconstructed_faces_last_assembly', 'riser_head_outlet_trace_evaluations',
                                         'riser_head_dissolved', 'riser_head_start_roots_found', 'riser_head_start_without_root', 'gas_flux_limited_steps',
                                         'gas_flux_limited_mass_kg', 'mass_balance_max_abs_liquid_kg', 'mass_balance_max_abs_gas_kg',
                                         'termination_reason', 'reached_time_s', 'status']}
    if not st:
        # running: last row of steps.csv
        sp = os.path.join(rdir, 'steps.csv')
        t, it, w = rd(sp, ['time_s', 'newton_iterations_total', 'wall_total_s'])
        res['cost'].update(reached_time_s=t[-1] if t else None, newton_iterations_total=it[-1] if it else None, wall_seconds=w[-1] if w else None,
                           termination_reason='RUNNING')
    # basis for the effects
    cyc = res['cycles']; n = res['established_cycles_at_end']
    if n:
        use = cyc[-n:]; basis = '%d established cycles' % n
    else:
        use = cyc[2:] if len(cyc) > 2 else cyc[-1:]; basis = 'cycles 3..%d (none established)' % len(cyc) if len(cyc) > 2 else 'last cycle only'
    res['effect_basis'] = basis
    res['effect_values'] = {}
    for q, _ in RESP:
        v = [c[q] for c in use if c.get(q) is not None]
        if v:
            res['effect_values'][q] = {'mean': sum(v) / len(v), 'min': min(v), 'max': max(v), 'n': len(v)}
    return res


def main():
    outd, runs, tag = sys.argv[1:4]
    A, B, C, D = sys.argv[4:8]
    extra = [a.split('=', 1) for a in sys.argv[8:]]
    os.makedirs(outd, exist_ok=True)
    R = {}
    for lab, rid in [('A', A), ('B', B), ('C', C), ('D', D)] + [(a, b) for a, b in extra]:
        rdir = os.path.join(runs, rid)
        if not os.path.isfile(os.path.join(rdir, 'front.csv')):
            R[lab] = {'run': rid, 'missing': True}; continue
        R[lab] = analyse_run(rdir); R[lab]['run'] = rid
    eff = {}
    if all(not R[k].get('missing') for k in 'ABCD'):
        for q, nm in RESP:
            y = {k: R[k]['effect_values'].get(q, {}).get('mean') for k in 'ABCD'}
            if any(v is None for v in y.values()):
                continue
            et = 0.5 * ((y['B'] - y['A']) + (y['D'] - y['C'])); eh = 0.5 * ((y['C'] - y['A']) + (y['D'] - y['B']))
            eth = 0.5 * ((y['D'] - y['C']) - (y['B'] - y['A']))
            spread = max(R[k]['effect_values'][q]['max'] - R[k]['effect_values'][q]['min'] for k in 'ABCD')
            eff[q] = {'label': nm, 'A': y['A'], 'B': y['B'], 'C': y['C'], 'D': y['D'], 'E_t': et, 'E_h': eh, 'E_th': eth,
                      'E_t_rel_A': et / y['A'] if y['A'] else None, 'E_h_rel_A': eh / y['A'] if y['A'] else None,
                      'E_th_rel_A': eth / y['A'] if y['A'] else None, 'cycle_to_cycle_spread_max': spread}
    out = {'tag': tag, 'factors': {'t': 'time scheme (BE -> BDF2)', 'h': 'spatial reconstruction (first order Roe -> MUSCL)'},
           'design': {'A': 'BE + Roe', 'B': 'BDF2 + Roe', 'C': 'BE + MUSCL', 'D': 'BDF2 + MUSCL'}, 'runs': R, 'effects': eff}
    json.dump(out, open(os.path.join(outd, 'doe_%s.json' % tag), 'w'), indent=1, default=str)
    for lab in R:
        r = R[lab]
        if r.get('missing'):
            print('%-4s MISSING %s' % (lab, r['run'])); continue
        c = r['cost']; b = r.get('bdf2') or {}
        print('%-4s %-16s %s t=%s cycles=%d est=%d basis=[%s] wall=%s newton=%s rej=%s bdf2=%s fallbacks=%s' % (
            lab, r['run'], c.get('termination_reason'), c.get('reached_time_s'), r['complete_cycles'], r['established_cycles_at_end'], r['effect_basis'],
            c.get('wall_seconds'), c.get('newton_iterations_total'), c.get('rejected_steps'), b.get('methods'), b.get('history_failures')))
        print('     T_k:', ' '.join('%.2f%s' % (q['period_s'], '*' if q['established'] else '') for q in r['cycles']))
        ev = r['effect_values']
        print('     ' + ' '.join('%s=%.4g' % (q.split('_')[0] + ('' if q.startswith('period') else '_' + q.split('_')[1]), ev[q]['mean']) for q, _ in RESP if q in ev))
        if r.get('junction'):
            print('     junction |dp_RL| max %.1f Pa mean %.1f Pa, j_g jump max %.2e' % (r['junction']['dp_RL_max_abs_Pa'], r['junction']['dp_RL_mean_abs_Pa'], r['junction']['jg_relative_jump_max']))
    for q, e in eff.items():
        print('%-24s A=%10.4g B=%10.4g C=%10.4g D=%10.4g | E_t=%+.3g (%+.2f%%) E_h=%+.3g (%+.2f%%) E_th=%+.3g (%+.2f%%) | spread %.3g' % (
            q, e['A'], e['B'], e['C'], e['D'], e['E_t'], 100 * (e['E_t_rel_A'] or 0), e['E_h'], 100 * (e['E_h_rel_A'] or 0), e['E_th'], 100 * (e['E_th_rel_A'] or 0),
            e['cycle_to_cycle_spread_max']))


main()
