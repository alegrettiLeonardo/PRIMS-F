"""Round 19 (P0.4 / P0.6): activity of the gas-flux limiter by face, gas level and stage of the cycle;
spatial qualification of the tracked gas penetration front; momentum ledger by front state.

usage: r19_front_limiter_audit.py OUT.json RUN_DIR [RUN_DIR ...]

Limiter (gas_flux_limiter.csv, one row per accepted step, face with the smallest Roe weight psi):
  * limited steps by face (cells from the junction), by donor gas content (decades of kg/m3) and by
    stage of the cycle (sealed pipe: seal -> gas penetration; penetration: until the tracked head
    leaves the riser; blowdown: until the next seal);
  * psi, and the ratio |F2_limited| / |F2_upwind| (1 when the limited flux is the material
    transport U2 u_g; larger when the donor bound beta U2 is the active constraint);
  * mass that crossed the limited faces, sum |F2_limited| A dt (kg), against the gas throughput.
Penetration front (riser_front.csv, fields.csv): at every snapshot with a tracked head, void
fraction of the cell below the head cell, of the head cell and of the cell above; speed of the head
against the gas velocity of the cell below (Rankine-Hugoniot speed of a contact, s = u_g).
Momentum ledger (momentum_ledger.csv): residual recomputed AFTER the front bookkeeping, by front
state; the residual of the converged assembly is in run_status.txt (binary r19c or later).
"""
import re, sys, csv, json, os, math, bisect, collections

AREA = math.pi * 0.05254 ** 2 / 4


_E3 = re.compile('(?<=[0-9])([+-][0-9]{3})[ ]*$')


def num(x):
    """float of a Fortran field; three-digit exponents are printed without the letter (1.0-100)"""
    try:
        return float(x)
    except ValueError:
        return float(_E3.sub(lambda m: 'E' + m.group(1), x.strip()))


def rd(path, cols):
    with open(path) as f:
        r = csv.reader(f); h = [c.strip() for c in next(r)]; idx = [h.index(c) for c in cols]
        o = [[] for _ in idx]
        for l in r:
            try:
                v = [num(l[i]) for i in idx]
            except (ValueError, IndexError):
                continue
            for a, b in zip(o, v):
                a.append(b)
    return o


def status(rdir):
    st = {}
    for l in open(os.path.join(rdir, 'run_status.txt')):
        if '=' in l:
            a, b = l.split('=', 1); st[a.strip()] = b.strip()
    return st


def audit(rdir):
    out = {'run': os.path.basename(rdir.rstrip('/'))}
    t, ev = rd(os.path.join(rdir, 'front.csv'), ['time_s', 'event'])
    seal = [t[i] for i in range(len(t)) if ev[i] == 1]; pen = [t[i] for i in range(len(t)) if ev[i] == 4]
    th, hc, hp, hs, ha = rd(os.path.join(rdir, 'riser_front.csv'), ['time_s', 'head_cell_from_junction', 'head_position_m', 'head_speed_m_s', 'head_alpha_B'])
    hout = [th[i] for i in range(1, len(th)) if hc[i] == 0 and hc[i - 1] > 0]
    marks = sorted([(q, 'sealed') for q in seal] + [(q, 'penetration') for q in pen] + [(q, 'blowdown') for q in hout])
    mt = [m[0] for m in marks]

    def stage(tt):
        k = bisect.bisect_right(mt, tt) - 1
        return marks[k][1] if k >= 0 else 'before_first_seal'
    ts, dt = rd(os.path.join(rdir, 'steps.csv'), ['time_s', 'dt_s'])
    step_dt = dict(zip(ts, dt))
    tl, nlim, psi, face, u2l, u2r, froe, fup, bnd, beta = rd(os.path.join(rdir, 'gas_flux_limiter.csv'),
        ['time_s', 'limited_faces', 'min_psi', 'face_left_cell', 'U2_L_kg_m3', 'U2_R_kg_m3', 'F2_roe_kg_m2_s', 'F2_upwind_kg_m2_s', 'bound_kg_m2_s', 'beta_m_s'])
    by_face = collections.Counter(); by_stage = collections.Counter(); by_level = collections.Counter(); psis = []; ratio = []
    mass = 0.0; mass_stage = collections.Counter(); dflux_mass = 0.0; stage_steps = collections.Counter()
    for i in range(len(tl)):
        stage_steps[stage(tl[i])] += 1
        if nlim[i] <= 0:
            continue
        flim = fup[i] + psi[i] * (froe[i] - fup[i])
        donor = u2l[i] if froe[i] > 0 else u2r[i]
        by_face[int(face[i])] += 1; by_stage[stage(tl[i])] += 1
        by_level[int(math.floor(math.log10(donor))) if donor > 0 else -999] += 1
        psis.append(psi[i])
        if fup[i] != 0:
            ratio.append(abs(flim / fup[i]))
        d = step_dt.get(tl[i], 0.0)
        mass += abs(flim) * AREA * d; mass_stage[stage(tl[i])] += abs(flim) * AREA * d; dflux_mass += abs(froe[i] - flim) * AREA * d
    psis.sort(); ratio.sort()
    q = lambda v, p: v[min(len(v) - 1, int(p * len(v)))] if v else None
    tc, mgin = rd(os.path.join(rdir, 'conservation.csv'), ['time_s', 'Mg_in_integral_kg'])
    out['limiter'] = {'steps': len(tl), 'limited_steps': len(psis), 'by_face_cell_index': dict(sorted(by_face.items())),
                      'by_stage': dict(by_stage), 'steps_by_stage': dict(stage_steps),
                      'by_donor_gas_decade_kg_m3': {('1e%d' % k if k > -999 else '0'): v for k, v in sorted(by_level.items())},
                      'psi_quantiles': {'min': psis[0] if psis else None, 'q25': q(psis, .25), 'median': q(psis, .5), 'q75': q(psis, .75), 'max': psis[-1] if psis else None},
                      'psi_below_1e-3': sum(1 for p in psis if p < 1e-3),
                      'ratio_limited_to_upwind': {'min': ratio[0] if ratio else None, 'median': q(ratio, .5), 'max': ratio[-1] if ratio else None, 'n': len(ratio)},
                      'mass_through_limited_faces_kg': mass, 'mass_through_limited_faces_by_stage_kg': dict(mass_stage),
                      'mass_difference_roe_minus_limited_kg': dflux_mass, 'gas_inflow_integral_kg': mgin[-1],
                      'fraction_of_gas_throughput': mass / mgin[-1] if mgin[-1] else None}
    # penetration front
    tf, s, thv, al, ug = rd(os.path.join(rdir, 'fields.csv'), ['time_s', 's_m', 'theta_rad', 'alpha', 'ug_m_s'])
    blocks = {}
    for i in range(len(tf)):
        blocks.setdefault(tf[i], []).append((thv[i], al[i], ug[i]))
    rows = []
    ncell = len(blocks[min(blocks)])
    for tt in sorted(blocks):
        k = bisect.bisect_right(th, tt) - 1
        # the head must be tracked at the last accepted step before the snapshot AND at the next one
        # (a snapshot written at the step of creation or exit of the head is not a head snapshot)
        if k < 0 or hc[k] <= 2 or k + 1 >= len(hc) or hc[k + 1] <= 2 or abs(hc[k + 1] - hc[k]) > 1:
            continue
        b = blocks[tt]
        if len(b) != ncell:
            continue
        npipe = sum(1 for x in b if x[0] < 0); c = int(hc[k])       # head cell: c-th riser cell
        if npipe + c >= len(b) or c < 3:
            continue
        below = b[npipe + c - 2]; head = b[npipe + c - 1]; above = b[npipe + c]
        rows.append({'t': tt, 'cell': c, 'alpha_below': below[1], 'alpha_head_cell': head[1], 'alpha_above': above[1], 'ug_below': below[2],
                     'head_speed': hs[k], 'alpha_B': ha[k], 'lag_s': tt - th[k]})
    if rows:
        ds = sorted(abs(r['head_speed'] - r['ug_below']) for r in rows)
        out['penetration_front'] = {'snapshots_with_head': len(rows),
            'alpha_below_min_max': [min(r['alpha_below'] for r in rows), max(r['alpha_below'] for r in rows)],
            'alpha_above_max': max(r['alpha_above'] for r in rows),
            'alpha_B_minus_alpha_below_max_abs': max(abs(r['alpha_B'] - r['alpha_below']) for r in rows),
            'head_speed_min_max_m_s': [min(r['head_speed'] for r in rows), max(r['head_speed'] for r in rows)],
            'abs_head_speed_minus_ug_below_m_s': {'max': max(ds), 'q95': ds[min(len(ds) - 1, int(0.95 * len(ds)))], 'mean': sum(ds) / len(ds)},
            'alpha_above_q95': sorted(r['alpha_above'] for r in rows)[min(len(rows) - 1, int(0.95 * len(rows)))],
            'transition_width_cells': 1, 'note': 'cells above the head cell hold no gas; the head cell average is the only intermediate value'}
    # momentum ledger by front state
    lp = os.path.join(rdir, 'momentum_ledger.csv')
    if os.path.isfile(lp):
        tm, rp, rr = rd(lp, ['time_s', 'R3_pipe_Pa', 'R3_riser_Pa'])
        tfr, evf, fcell = rd(os.path.join(rdir, 'front.csv'), ['time_s', 'event', 'front_cell_from_junction'])
        hev = rd(os.path.join(rdir, 'riser_front.csv'), ['time_s', 'head_event'])[1]
        g = collections.defaultdict(lambda: {'steps': 0, 'max_abs_pipe_Pa': 0.0, 'max_abs_total_Pa': 0.0})
        for i in range(min(len(tm), len(tfr), len(th))):
            k = ('pipe front' if fcell[i] > 0 else 'no pipe front') + ' / ' + ('riser head' if hc[i] > 0 else 'no riser head') + (' / event' if (evf[i] != 0 or hev[i] != 0) else '')
            e = g[k]; e['steps'] += 1; e['max_abs_pipe_Pa'] = max(e['max_abs_pipe_Pa'], abs(rp[i])); e['max_abs_total_Pa'] = max(e['max_abs_total_Pa'], abs(rp[i] + rr[i]))
        out['momentum_ledger_after_bookkeeping'] = dict(g)
    st = status(rdir)
    out['run_status'] = {k: st.get(k) for k in ['momentum_converged_residual_max_abs_pipe_riser_Pa', 'momentum_converged_residual_max_abs_total_Pa',
        'front_rh_liquid_max_abs_kg_m2_s', 'front_rh_gas_max_abs_kg_m2_s', 'front_rh_momentum_max_abs_Pa', 'front_momentum_jump', 'conservative_remaps',
        'remap_conservation_defect_max_abs_nondim', 'front_formed', 'front_crossings_upstream', 'front_crossings_downstream', 'front_vanished',
        'riser_head_created', 'riser_head_crossings_up', 'riser_head_crossings_down', 'front_lax_violations', 'gas_mass_min_cell_kg_m3',
        'gas_flux_limited_steps', 'gas_flux_limited_face_evaluations', 'gas_flux_limited_mass_kg', 'newton_gas_exponential_updates',
        'boundary_jacobian_forward_evaluations', 'mass_balance_max_abs_liquid_kg', 'mass_balance_max_abs_gas_kg'] if st.get(k) is not None}
    for k in st:
        if k.startswith('gas_residual_U2'):
            out.setdefault('gas_residual_bins', {})[k] = st[k]
    return out


def main():
    res = [audit(r) for r in sys.argv[2:]]
    json.dump(res, open(sys.argv[1], 'w'), indent=1)
    for o in res:
        l = o['limiter']
        print('%s: limited %d of %d steps; faces %s; stages %s; donor decades %s' % (o['run'], l['limited_steps'], l['steps'], l['by_face_cell_index'], l['by_stage'], l['by_donor_gas_decade_kg_m3']))
        print('   psi %s  psi<1e-3: %d  |F_lim/F_up| %s' % (l['psi_quantiles'], l['psi_below_1e-3'], l['ratio_limited_to_upwind']))
        print('   mass through limited faces %.3e kg (%.2e of the gas inflow %.4f kg); Roe - limited %.3e kg' % (
            l['mass_through_limited_faces_kg'], l['fraction_of_gas_throughput'] or 0, l['gas_inflow_integral_kg'], l['mass_difference_roe_minus_limited_kg']))
        if 'penetration_front' in o:
            print('   head:', o['penetration_front'])
        for k, v in o.get('momentum_ledger_after_bookkeeping', {}).items():
            print('   ledger %-44s steps %5d  max|R3_pipe| %.3e  max|R3_pipe+R3_riser| %.3e Pa' % (k, v['steps'], v['max_abs_pipe_Pa'], v['max_abs_total_Pa']))


main()
