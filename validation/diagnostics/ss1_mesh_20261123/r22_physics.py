"""Round 22 (P3.1-P3.3): physical decomposition of the last established SS1 cycle of a run.

From monitor.csv, fields.csv, front.csv and riser_front.csv (no solver call):

 1. stages (seal -> riser free of gas -> gas at the riser base -> head at the top -> next seal), as in
    r19_cycle_qualification (same events as Balino, Burr & Nemoto 2010, section 7);
 2. gas compression of the pipeline while the junction is sealed. With the junction sealed no gas leaves the
    pipeline, so  (formation + production) = dM_g,pipe / mdot_g0  exactly, and for a linear gas EOS p = K rho_g
    with nearly uniform pipeline pressure  M_g = p V_g / K:
        dM_g = (p1 V1 - p0 V0)/K = [ V0 (p1 - p0) + p1 (V1 - V0) ] / K
    (pressure rise at the initial gas volume + volume change at the final pressure). V_g is the gas volume of the
    pipeline, integral of A alpha ds. Interpretation only: the solver is the distributed model;
 3. pressure difference between the riser base and the separator split with the momentum equation integrated
    over the riser cells:  p_b - p_s = gravity + friction + d/dt(int U3 ds) + [rho u^2]_top - [rho u^2]_base,
    gravity = sum rho_m g sin(theta) ds, friction = sum 2 f rho_m j|j|/D ds (Fanning, Chen 1979 turbulent,
    16/Re laminar, linear blend 2000-2300 as in the solver), the last two from the stored fields (0.5 s);
 4. blowdown: riser-averaged void fraction, its maximum, largest local void fraction and Froude number with
    time and position, outlet superficial velocities.

usage: r22_physics.py RUN_DIR OUT.json Kgas_m2_s2 [D=0.05254 Lp=57.4 eps=4.6e-5 mul=0.89e-3 mug=1.85e-5 g=9.81 Ps=208000 mdot_g=...]
"""
import json
import math
import os
import sys
import types

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(os.environ.get('R19_TOOLS', HERE), 'r19_cycle_qualification.py')).read()
_src = _src[:_src.rindex('\nmain()')]
cq = types.ModuleType('r19_cycle_qualification')
exec(compile(_src, 'r19_cycle_qualification.py', 'exec'), cq.__dict__)


def fanning(re, epsd):
    def chen(r):
        a = epsd / 3.7065 - 5.0452 / r * math.log10(epsd ** 1.1098 / 2.8257 + 5.8506 / r ** 0.8981)
        return 0.25 / (-2.0 * math.log10(a)) ** 2
    if re <= 0:
        return 0.0
    if re < 2000:
        return 16.0 / re
    if re > 2300:
        return chen(re)
    return ((re - 2000) * chen(2300.0) + (2300 - re) * 16.0 / 2000) / 300


def main():
    rdir, out_path, K = sys.argv[1], sys.argv[2], float(sys.argv[3])
    P = dict(D=0.05254, Lp=57.4, eps=4.6e-5, mul=0.89e-3, mug=1.85e-5, g=9.81, Ps=208000.0, mdot_g=2.8714e-4)
    for a in sys.argv[4:]:
        k, v = a.split('='); P[k] = float(v)
    A = math.pi * P['D'] ** 2 / 4
    res, _, _ = cq.analyse(rdir)
    ne = res['established_cycles_at_end']
    cyc = res['cycles'][-ne:] if ne else res['cycles'][-1:]
    c = cyc[-1]
    t0, t1 = c['t_seal_s'], c['t_seal_s'] + c['period_s']
    ev = {'seal': t0, 'riser_full': c.get('t_riser_full_s'), 'penetration': c.get('t_penetration_s'), 'head_out': c.get('t_head_out_s'), 'next_seal': t1}
    mon = np.genfromtxt(os.path.join(rdir, 'monitor.csv'), delimiter=',', names=True)
    m = (mon['time_s'] >= t0) & (mon['time_s'] <= t1)
    tm = mon['time_s'][m]
    f = np.genfromtxt(os.path.join(rdir, 'fields.csv'), delimiter=',', names=True)
    sel = (f['time_s'] >= t0 - 1.0) & (f['time_s'] <= t1 + 1.0)
    f = f[sel]
    times = np.unique(f['time_s'])
    s0 = f['s_m'][f['time_s'] == times[0]]
    n = len(s0)
    ip = s0 < P['Lp']
    dsp = (s0[ip][1] - s0[ip][0]); dsr = (s0[~ip][1] - s0[~ip][0])
    ds = np.where(ip, dsp, dsr)
    rows = []
    U3r = []
    for t in times:
        q = f[f['time_s'] == t]
        if len(q) != n:
            q = q[-n:]
        al, rl, rg, ul, ug, th, p = q['alpha'], q['rhol_kg_m3'], q['rhog_kg_m3'], q['ul_m_s'], q['ug_m_s'], q['theta_rad'], q['p_Pa']
        rm = (1 - al) * rl + al * rg
        j = (1 - al) * ul + al * ug
        mu = P['mul'] * (1 - al) + P['mug'] * al
        re = rm * np.abs(j) * P['D'] / mu
        ff = np.array([fanning(x, P['eps'] / P['D']) for x in re])
        fr = 2 * ff * rm * j * np.abs(j) / P['D']
        r = ~ip
        grav = float(np.sum((rm * P['g'] * np.sin(th) * ds)[r]))
        fric = float(np.sum((fr * ds)[r]))
        u3 = (1 - al) * rl * ul + al * rg * ug
        mom = (1 - al) * rl * ul ** 2 + al * rg * ug ** 2
        ir = np.nonzero(r)[0]
        U3r.append(float(np.sum((u3 * ds)[r])))
        vg_pipe = float(np.sum((al * ds)[ip]) * A)
        mg_pipe = float(np.sum((al * rg * ds)[ip]) * A)
        pg_pipe = float(np.sum((al * p * ds)[ip]) / max(np.sum((al * ds)[ip]), 1e-300))
        frj = np.abs(j) / math.sqrt(P['g'] * P['D'])
        k_a = ir[np.argmax(al[r])]; k_f = ir[np.argmax(frj[r])]
        rows.append(dict(t=float(t), p_base_cell=float(p[ir[0]]), p_top_cell=float(p[ir[-1]]), gravity=grav, friction=fric,
                         conv=float(mom[ir[-1]] - mom[ir[0]]), alpha_riser_mean=float(np.sum((al * ds)[r]) / np.sum(ds[r])),
                         alpha_max=float(al[k_a]), s_alpha_max=float(s0[k_a] - P['Lp']), fr_max=float(frj[k_f]), s_fr_max=float(s0[k_f] - P['Lp']),
                         alpha_at_fr_max=float(al[k_f]), Vg_pipe=vg_pipe, Mg_pipe=mg_pipe, p_gas_pipe=pg_pipe,
                         alpha_pipe_mean=float(np.sum((al * ds)[ip]) / np.sum(ds[ip])),
                         jl_top=float((1 - al[ir[-1]]) * ul[ir[-1]]), jg_top=float(al[ir[-1]] * ug[ir[-1]]),
                         jl_base=float((1 - al[ir[0]]) * ul[ir[0]]), jg_base=float(al[ir[0]] * ug[ir[0]])))
    tt = np.array([r_['t'] for r_ in rows]); U3r = np.array(U3r)
    dU3 = np.gradient(U3r, tt)
    for r_, d in zip(rows, dU3):
        r_['inertia'] = float(d)
        r_['sum_terms'] = r_['gravity'] + r_['friction'] + r_['inertia'] + r_['conv']
        r_['dp_cells'] = r_['p_base_cell'] - r_['p_top_cell']
    rows = [r_ for r_ in rows if t0 <= r_['t'] <= t1]
    pb = mon['p_riser_base_Pa'][m]
    imax, imin = int(np.argmax(pb)), int(np.argmin(pb))

    def near(t):
        return min(rows, key=lambda r_: abs(r_['t'] - t))
    out = {'run': os.path.basename(rdir.rstrip('/')), 'K_gas_m2_s2': K, 'established_cycles': ne, 'cycle': {k: v for k, v in c.items() if isinstance(v, (int, float)) or v is None},
           'events_s': ev, 'parameters': P}
    out['pressure'] = {'p_base_max_bar': float(pb[imax] / 1e5), 't_max_s': float(tm[imax]), 'p_base_min_bar': float(pb[imin] / 1e5), 't_min_s': float(tm[imin]),
                       'amplitude_bar': float((pb[imax] - pb[imin]) / 1e5),
                       'p_in_max_bar': float(mon['p_in_Pa'][m].max() / 1e5), 'p_in_min_bar': float(mon['p_in_Pa'][m].min() / 1e5),
                       'p_separator_bar': float(np.mean(mon['p_separator_Pa'][m]) / 1e5)}
    for tag, tx in (('at_p_max', float(tm[imax])), ('at_p_min', float(tm[imin]))):
        r_ = near(tx)
        out['pressure'][tag] = {k: r_[k] for k in ('t', 'gravity', 'friction', 'inertia', 'conv', 'sum_terms', 'dp_cells', 'alpha_riser_mean', 'alpha_max', 'jl_top', 'jg_top')}
    a, b = out['pressure']['at_p_max'], out['pressure']['at_p_min']
    out['pressure']['amplitude_split_bar'] = {k: (a[k] - b[k]) / 1e5 for k in ('gravity', 'friction', 'inertia', 'conv', 'sum_terms', 'dp_cells')}
    # gas compression while sealed
    if ev['penetration']:
        r0, r1 = near(t0), near(ev['penetration'])
        dM = r1['Mg_pipe'] - r0['Mg_pipe']
        mgp = mon['Mg_pipe_kg'][m]
        i0 = 0; i1 = int(np.argmin(np.abs(tm - ev['penetration'])))
        dM_mon = float(mgp[i1] - mgp[i0])
        out['compression'] = {
            't_sealed_s': ev['penetration'] - t0, 'dM_gas_pipe_monitor_kg': dM_mon, 'dM_over_mdot_s': dM_mon / P['mdot_g'],
            'p_gas_seal_bar': r0['p_gas_pipe'] / 1e5, 'p_gas_unseal_bar': r1['p_gas_pipe'] / 1e5,
            'Vg_seal_m3': r0['Vg_pipe'], 'Vg_unseal_m3': r1['Vg_pipe'],
            'dM_fields_kg': dM, 'dM_lumped_pV_over_K_kg': (r1['p_gas_pipe'] * r1['Vg_pipe'] - r0['p_gas_pipe'] * r0['Vg_pipe']) / K,
            'dM_pressure_rise_kg': r0['Vg_pipe'] * (r1['p_gas_pipe'] - r0['p_gas_pipe']) / K,
            'dM_volume_change_kg': r1['p_gas_pipe'] * (r1['Vg_pipe'] - r0['Vg_pipe']) / K,
            'alpha_pipe_mean_seal': r0['alpha_pipe_mean'], 'alpha_pipe_mean_unseal': r1['alpha_pipe_mean']}
    # blowdown
    ka = max(rows, key=lambda r_: r_['alpha_max']); kf = max(rows, key=lambda r_: r_['fr_max']); km = max(rows, key=lambda r_: r_['alpha_riser_mean'])
    out['blowdown'] = {'alpha_max': ka['alpha_max'], 't_alpha_max_s': ka['t'], 's_alpha_max_m': ka['s_alpha_max'],
                       't_alpha_max_minus_head_out_s': (ka['t'] - ev['head_out']) if ev['head_out'] else None,
                       'froude_max': kf['fr_max'], 't_froude_max_s': kf['t'], 's_froude_max_m': kf['s_fr_max'], 'alpha_at_froude_max': kf['alpha_at_fr_max'],
                       'alpha_riser_mean_max': km['alpha_riser_mean'], 't_alpha_riser_mean_max_s': km['t'],
                       'jl_out_max_m_s': float(mon['jl_out_m_s'][m].max()), 'jl_out_min_m_s': float(mon['jl_out_m_s'][m].min()),
                       'jg_out_max_m_s': float(mon['jg_out_m_s'][m].max()),
                       'alpha_riser_base_max': float(mon['alpha_riser_base'][m].max()), 'alpha_out_max': float(mon['alpha_out'][m].max()),
                       'mdot_l_out_max_kg_s': float(mon['mdot_l_out_kg_s'][m].max()), 'mdot_g_out_max_kg_s': float(mon['mdot_g_out_kg_s'][m].max()),
                       'mdot_l_out_min_kg_s': float(mon['mdot_l_out_kg_s'][m].min())}
    out['series'] = {k: [r_[k] for r_ in rows] for k in ('t', 'gravity', 'friction', 'inertia', 'conv', 'dp_cells', 'alpha_riser_mean', 'alpha_max', 'fr_max', 'Mg_pipe', 'Vg_pipe', 'p_gas_pipe')}
    json.dump(out, open(out_path, 'w'), indent=1)
    c_ = out.get('compression', {})
    print(out['run'], 'cycle %.2f..%.2f' % (t0, t1), 'stages', ' '.join('%s=%.2f' % (k[6:-2], c[k]) for k in ('stage_formation_s', 'stage_production_s', 'stage_penetration_s', 'stage_blowdown_s') if c.get(k) is not None))
    print('  p_base max/min %.4f/%.4f bar  amplitude %.4f  split(bar): %s' % (out['pressure']['p_base_max_bar'], out['pressure']['p_base_min_bar'], out['pressure']['amplitude_bar'],
          ' '.join('%s=%.4f' % kv for kv in out['pressure']['amplitude_split_bar'].items())))
    print('  at p_min: alpha_riser_mean %.4f  at p_max: %.4f' % (b['alpha_riser_mean'], a['alpha_riser_mean']))
    if c_:
        print('  sealed %.2f s  dM/mdot %.2f s  p_gas %.4f->%.4f bar  Vg %.5f->%.5f m3  dM %.4e (pV/K %.4e: dp %.4e, dV %.4e)' % (
            c_['t_sealed_s'], c_['dM_over_mdot_s'], c_['p_gas_seal_bar'], c_['p_gas_unseal_bar'], c_['Vg_seal_m3'], c_['Vg_unseal_m3'],
            c_['dM_gas_pipe_monitor_kg'], c_['dM_lumped_pV_over_K_kg'], c_['dM_pressure_rise_kg'], c_['dM_volume_change_kg']))
    bd = out['blowdown']
    print('  blowdown: alpha_max %.4f at s=%.2f m (t-head_out %s s)  Fr_max %.3f at s=%.2f (alpha %.3f)  riser-mean alpha max %.4f  jl_out %.3f..%.3f  jg_out max %.3f' % (
        bd['alpha_max'], bd['s_alpha_max_m'], ('%.2f' % bd['t_alpha_max_minus_head_out_s']) if bd['t_alpha_max_minus_head_out_s'] is not None else '-',
        bd['froude_max'], bd['s_froude_max_m'], bd['alpha_at_froude_max'], bd['alpha_riser_mean_max'], bd['jl_out_min_m_s'], bd['jl_out_max_m_s'], bd['jg_out_max_m_s']))


main()
