"""Round 21: temporal and spatial refinement of the SS1 limit cycle per scheme (A Euler+Roe, B BDF2+Roe,
C Euler+MUSCL, D BDF2+MUSCL), with the round-19 cycle criteria and the round-19 rule for observed orders
(three levels, constant ratio, monotone differences, order in [0.5, 2.5]; otherwise no order, no extrapolation).

usage: r21_refinement.py OUT.json RUNS_DIR SCHEME:N:DTMAX:RUN [...]
"""
import json, math, os, sys, types

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(os.environ.get('R19_TOOLS', HERE), 'r19_cycle_qualification.py')).read()
_src = _src[:_src.rindex('\nmain()')]
cq = types.ModuleType('r19_cycle_qualification'); exec(compile(_src, 'r19_cycle_qualification.py', 'exec'), cq.__dict__)

Q = ['period_s', 'p_in_amplitude_bar', 'x_max_m', 'stage_formation_s', 'stage_production_s', 'stage_penetration_s', 'stage_blowdown_s']


def main():
    out_path, runs = sys.argv[1:3]
    items = []
    for a in sys.argv[3:]:
        sch, n, dt, run = a.split(':'); items.append((sch, int(n), float(dt), run))
    R = {}
    for sch, n, dt, run in items:
        d = os.path.join(runs, run)
        if not os.path.isfile(os.path.join(d, 'front.csv')):
            continue
        try:
            res, _, _ = cq.analyse(d)
        except ValueError as ex:
            # a run that stopped right after a seal has an empty last cycle: analyse its complete cycles only
            print('note:', run, 'analysis failed (%s); skipped' % ex)
            continue
        cyc = res['cycles']; ne = res['established_cycles_at_end']
        use = cyc[-ne:] if ne else (cyc[2:] if len(cyc) > 2 else cyc[-1:])
        st = cq.status(d)
        e = {'scheme': sch, 'N': n, 'dt_max_s': dt, 'run': run, 'status': st.get('status'), 'termination_reason': st.get('termination_reason'),
             'reached_time_s': float(st['reached_time_s']) if 'reached_time_s' in st else None, 'complete_cycles': len(cyc),
             'established_cycles_at_end': ne, 'qualified': ne >= 5,
             'basis': ('%d established cycles' % ne) if ne else ('cycles 3..%d, none established' % len(cyc) if len(cyc) > 2 else 'last cycle only'),
             'dt_mean_s': (float(st['reached_time_s']) / int(st['accepted_steps'])) if 'accepted_steps' in st else None}
        for q in Q:
            v = [c[q] for c in use if c.get(q) is not None]
            if v:
                e[q] = sum(v) / len(v)
        R['%s_N%d_dt%g' % (sch, n, dt)] = e
    # temporal series per scheme on each mesh, spatial series per scheme at each dt
    ref = {'temporal': {}, 'spatial': {}}
    for sch in sorted({i[0] for i in items}):
        for n in sorted({i[1] for i in items}):
            lv = sorted([(e['dt_max_s'], e) for e in R.values() if e['scheme'] == sch and e['N'] == n and 'period_s' in e and e['established_cycles_at_end'] >= 1], key=lambda x: -x[0])
            if len(lv) >= 2:
                t = {'dt_max_s': [a for a, _ in lv], 'qualified': [b['qualified'] for _, b in lv]}
                for q in Q:
                    if all(q in b for _, b in lv):
                        t[q] = [b[q] for _, b in lv]
                        if len(lv) >= 3:
                            t[q + '_order'] = cq.order3([a for a, _ in lv[-3:]], [b[q] for _, b in lv[-3:]])
                ref['temporal']['%s_N%d' % (sch, n)] = t
        for dt in sorted({i[2] for i in items}):
            lv = sorted([(e['N'], e) for e in R.values() if e['scheme'] == sch and e['dt_max_s'] == dt and 'period_s' in e and e['established_cycles_at_end'] >= 1])
            if len(lv) >= 2:
                t = {'N': [a for a, _ in lv], 'qualified': [b['qualified'] for _, b in lv]}
                for q in Q:
                    if all(q in b for _, b in lv):
                        t[q] = [b[q] for _, b in lv]
                ref['spatial']['%s_dt%g' % (sch, dt)] = t
    fig = {'temporal': {}, 'spatial': {}}
    for e in R.values():
        # figure: only runs with at least one established cycle (a stopped run's first interval is a transient)
        if 'period_s' not in e or e['established_cycles_at_end'] < 1:
            continue
        if e['N'] == 51:
            fig['temporal'].setdefault(e['scheme'], []).append([e['dt_max_s'], e['period_s']])
        if e['dt_max_s'] == 0.0625:
            fig['spatial'].setdefault(e['scheme'], []).append([e['N'], e['period_s']])
    json.dump({'runs': R, 'refinement': ref, 'temporal': fig['temporal'], 'spatial': fig['spatial']}, open(out_path, 'w'), indent=1)
    for k, e in sorted(R.items()):
        print('%-18s %-26s %s t=%s cycles=%d est=%d %s T=%s dp=%s x=%s form=%s prod=%s pen=%s blow=%s' % (
            k, e['run'], e['termination_reason'], e['reached_time_s'], e['complete_cycles'], e['established_cycles_at_end'],
            'QUALIFIED' if e['qualified'] else '-', *[('%.3f' % e[q]) if q in e else '-' for q in Q]))
    for kind in ('temporal', 'spatial'):
        for k, t in ref[kind].items():
            print(kind, k, {q: t[q] for q in t if q in ('dt_max_s', 'N', 'period_s', 'p_in_amplitude_bar', 'x_max_m')},
                  {q: t[q] for q in t if q.endswith('_order')})


main()
