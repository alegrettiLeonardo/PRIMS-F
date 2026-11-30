"""Round 22 (P2.1): 2^3 factorial analysis of the SS1 limit cycle.

Factors (coded -1/+1): t = time integration (Euler / BDF2), h = spatial reconstruction (first order / MUSCL),
e = gas equation of state (dissertation barotropic Cg = 343 m/s / Burr isothermal R T).
Runs: A(---) B(+--) C(-+-) D(++-) E(--+) F(+-+) G(-++) H(+++).

Responses are means over the established cycles at the end of each run (round-19 criteria, frozen):
period, inlet pressure excursion, flooded length, stage durations, largest void fraction and Froude number in
the riser, peaks of the outlet mass flows, inventories, CPU cost. Effects by the +-1 contrast
E_I = (1/4) sum_k Q_k prod_{j in I} x_kj. A saturated 2^3 design without replication has no independent error
estimate: no statistical significance is claimed. Reported next to every effect: the largest cycle-to-cycle
spread of the response among the established cycles of the eight runs (deterministic dispersion, NOT a
replication variance) and the event-time resolution (one accepted time step).

usage: r22_doe23.py OUT.json LABEL:RUN_DIR [x8, labels A..H]
"""
import json
import math
import os
import sys
import types

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(os.environ.get('R19_TOOLS', HERE), 'r19_cycle_qualification.py')).read()
_src = _src[:_src.rindex('\nmain()')]
cq = types.ModuleType('r19_cycle_qualification')
exec(compile(_src, 'r19_cycle_qualification.py', 'exec'), cq.__dict__)

CODE = {'A': (-1, -1, -1), 'B': (1, -1, -1), 'C': (-1, 1, -1), 'D': (1, 1, -1),
        'E': (-1, -1, 1), 'F': (1, -1, 1), 'G': (-1, 1, 1), 'H': (1, 1, 1)}
EFFECTS = [('t', (0,)), ('h', (1,)), ('e', (2,)), ('th', (0, 1)), ('te', (0, 2)), ('he', (1, 2)), ('the', (0, 1, 2))]
CYCLE_Q = ['period_s', 'p_in_amplitude_bar', 'p_riser_base_amplitude_bar', 'x_max_m', 'stage_formation_s', 'stage_production_s',
           'stage_penetration_s', 'stage_blowdown_s', 'mdot_g_out_max_kg_s', 'mdot_l_out_max_kg_s']


def monitor_extras(rdir, t0, t1):
    """inventories and pressure extremes of the window [t0, t1] (established cycles)"""
    cols = ['time_s', 'p_riser_base_Pa', 'Mg_kg', 'Ml_kg', 'Mg_pipe_kg', 'Mg_riser_kg', 'Ml_riser_kg', 'p_in_Pa']
    t, pb, mg, ml, mgp, mgr, mlr, pin = cq.rd(os.path.join(rdir, 'monitor.csv'), cols)
    idx = [i for i, x in enumerate(t) if t0 <= x <= t1]
    if not idx:
        return {}
    sel = lambda v: [v[i] for i in idx]
    tt = sel(t)
    def mean(v):
        v = sel(v)
        return sum(0.5 * (v[i] + v[i + 1]) * (tt[i + 1] - tt[i]) for i in range(len(v) - 1)) / (tt[-1] - tt[0])
    return {'p_riser_base_max_bar': max(sel(pb)) / 1e5, 'p_riser_base_min_bar': min(sel(pb)) / 1e5,
            'p_in_max_bar': max(sel(pin)) / 1e5, 'p_in_min_bar': min(sel(pin)) / 1e5,
            'Mg_mean_kg': mean(mg), 'Mg_max_kg': max(sel(mg)), 'Mg_min_kg': min(sel(mg)),
            'Ml_mean_kg': mean(ml), 'Ml_riser_min_kg': min(sel(mlr)), 'Ml_riser_max_kg': max(sel(mlr)),
            'Mg_riser_max_kg': max(sel(mgr))}


def main():
    out_path = sys.argv[1]
    runs = dict(a.split(':', 1) for a in sys.argv[2:])
    R = {}
    for lab, rdir in runs.items():
        if not os.path.isfile(os.path.join(rdir, 'front.csv')):
            continue
        res, _, _ = cq.analyse(rdir)
        cyc = res['cycles']; ne = res['established_cycles_at_end']
        use = cyc[-ne:] if ne else []
        st = cq.status(rdir)
        e = {'run': os.path.basename(rdir.rstrip('/')), 'code': CODE.get(lab[0]), 'status': st.get('status'),
             'termination_reason': st.get('termination_reason'), 'reached_time_s': float(st.get('reached_time_s', 'nan')),
             'accepted_steps': int(st.get('accepted_steps', 0)), 'rejected_steps': int(st.get('rejected_steps', 0)),
             'complete_cycles': len(cyc), 'established_cycles_at_end': ne, 'qualified': ne >= 5,
             'cpu_seconds': float(st.get('cpu_seconds', 'nan')), 'dt_mean_s': res.get('dt_mean_s'),
             'mass_balance_max_abs_kg': res.get('mass_balance_max_abs_kg'),
             'backward_euler_steps': st.get('backward_euler_steps'), 'bdf2_steps': st.get('bdf2_steps')}
        resp, spread = {}, {}
        for q in CYCLE_Q:
            v = [c[q] for c in use if c.get(q) is not None]
            if v:
                resp[q] = sum(v) / len(v); spread[q] = max(v) - min(v)
        ex = res.get('riser_extremes', {})
        for q in ('alpha_max', 'froude_max'):
            if q in ex:
                resp[q] = ex[q]
        e['riser_extremes'] = {k: ex.get(k) for k in ('alpha_max', 'alpha_max_at_t_s_theta', 'froude_max', 'froude_max_at_t_s_theta_alpha')}
        if use:
            resp.update(monitor_extras(rdir, use[0]['t_seal_s'], use[-1]['t_seal_s'] + use[-1]['period_s']))
        resp['cpu_seconds'] = e['cpu_seconds']
        if all(k in resp for k in ('stage_formation_s', 'stage_production_s', 'stage_penetration_s', 'stage_blowdown_s')):
            resp['stage_sum_s'] = sum(resp[k] for k in ('stage_formation_s', 'stage_production_s', 'stage_penetration_s', 'stage_blowdown_s'))
        e['responses'] = resp; e['cycle_spread'] = spread
        e['poincare_return_last'] = use[-1].get('poincare_return') if use else None
        R[lab] = e
    out = {'runs': R, 'design': {k: dict(zip('the', v)) for k, v in CODE.items()}}
    labs = [l for l in 'ABCDEFGH' if l in R and R[l]['qualified']]
    if len(labs) == 8:
        eff = {}
        for q in sorted(set.intersection(*[set(R[l]['responses']) for l in labs])):
            Q = {l: R[l]['responses'][q] for l in labs}
            d = {'mean': sum(Q.values()) / 8}
            for name, idx in EFFECTS:
                d[name] = sum(Q[l] * math.prod(CODE[l][j] for j in idx) for l in labs) / 4
            d['max_cycle_spread'] = max((R[l]['cycle_spread'].get(q, 0.0) for l in labs), default=0.0)
            # conditional effects of the EOS at each numerical scheme, and of the numerics at each EOS
            d['e_at_A,B,C,D'] = [Q['E'] - Q['A'], Q['F'] - Q['B'], Q['G'] - Q['C'], Q['H'] - Q['D']]
            d['t_at_baro,iso'] = [((Q['B'] - Q['A']) + (Q['D'] - Q['C'])) / 2, ((Q['F'] - Q['E']) + (Q['H'] - Q['G'])) / 2]
            d['h_at_baro,iso'] = [((Q['C'] - Q['A']) + (Q['D'] - Q['B'])) / 2, ((Q['G'] - Q['E']) + (Q['H'] - Q['F'])) / 2]
            eff[q] = d
        out['effects'] = eff
        out['event_time_resolution_s'] = max(R[l]['dt_mean_s'] for l in labs)
    else:
        out['effects'] = None
        out['missing_or_unqualified'] = [l for l in 'ABCDEFGH' if l not in labs]
    json.dump(out, open(out_path, 'w'), indent=1)
    hdr = ['period_s', 'p_in_amplitude_bar', 'x_max_m', 'alpha_max', 'froude_max', 'stage_formation_s', 'stage_production_s',
           'stage_penetration_s', 'stage_blowdown_s', 'mdot_g_out_max_kg_s', 'mdot_l_out_max_kg_s', 'cpu_seconds']
    print('run  est ' + ' '.join('%12s' % h[:12] for h in hdr))
    for l in 'ABCDEFGH':
        if l in R:
            print('%-4s %3d ' % (l, R[l]['established_cycles_at_end']) + ' '.join('%12.5g' % R[l]['responses'].get(h, float('nan')) for h in hdr))
    if out['effects']:
        print('effect ' + ' '.join('%12s' % h[:12] for h in hdr))
        for name, _ in EFFECTS:
            print('%-6s ' % name + ' '.join('%12.4g' % out['effects'][h][name] for h in hdr if h in out['effects']))
        print('spread ' + ' '.join('%12.4g' % out['effects'][h]['max_cycle_spread'] for h in hdr if h in out['effects']))


main()
