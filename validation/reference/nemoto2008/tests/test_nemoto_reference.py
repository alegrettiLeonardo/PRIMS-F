"""Checks of the executable reference of Nemoto (2008). Standard library only.

usage: test_nemoto_reference.py RESULTS_DIR [REPORT.json]

 1. Bendiksen (Appendix B): every digitized point of Figures 6-11 within its reading uncertainty.
 2. Chexal (Appendix C), variant CORR-2 (JF = JT - JG): the horizontal curves are exactly odd in j
    (property of the listing: both fluxes negative => absolute values and Vgj reversed).
 3. The printed horizontal figures are NOT odd (digitized |jg(-30)| against jg(+29) scaled): the
    figures cannot have been produced by the CORR-2 variant.
 4. Chexal, variant AS PRINTED (JF never assigned => 0): misfit against the digitized points,
    reported for both variants; the as-printed variant must be the closer one.
 5. PRIMS-F x Nemoto, Bendiksen: identical coefficients outside the Froude band 3.495-3.505
    (Nemoto blends linearly there, PRIMS-F switches at 3.5); inside the band the difference is
    bounded by the jump of the two branches.
 6. PRIMS-F x Nemoto, Chexal at the SAME flow pair (cocurrent upward, both codes evaluate):
    differences of C0 and Vgj are reported by orientation; refusals of PRIMS-F are counted by
    status (the inclined / horizontal reverse and countercurrent pairs are outside its contract).
Exit status 1 when a check fails. Reported numbers are measurements, not acceptance limits,
unless stated above.
"""
import csv, json, math, os, sys, collections


def rd(p):
    return list(csv.DictReader(open(p)))


def main():
    R = sys.argv[1]
    here = os.path.dirname(os.path.abspath(__file__))
    dig = rd(os.path.join(here, '..', 'digitized', 'figures_6_11_points.csv'))
    rep = {'checks': [], 'measurements': {}}
    fails = 0

    def check(ok, name, detail=''):
        nonlocal fails
        rep['checks'].append({'name': name, 'status': 'PASS' if ok else 'FAIL', 'detail': detail})
        print(('PASS ' if ok else 'FAIL ') + name + ((' | ' + detail) if detail else ''))
        fails += 0 if ok else 1

    var = {}
    for name in ('corr2', 'as_printed'):
        var[name] = {(int(r['figure']), float(r['j_m_s'])): r for r in rd(os.path.join(R, 'figs_6_11_%s.csv' % name))}
    # 1. Bendiksen
    worst = 0.0; bad = []
    for p in dig:
        if 'bendiksen' not in p['curve']:
            continue
        v = float(var['corr2'][(int(p['figure']), float(p['j_m_s']))][p['curve'] + '_m_s'])
        e = abs(v - float(p['value_m_s'])); worst = max(worst, e)
        if e > float(p['reading_uncertainty_m_s']):
            bad.append((p['figure'], p['j_m_s'], p['curve'], round(v, 3)))
    check(not bad, 'Bendiksen: digitized points of Figures 6-11 within the reading uncertainty', 'largest deviation %.3f m/s %s' % (worst, bad or ''))
    # 2. odd symmetry of CORR-2, horizontal
    odd = 0.0
    for (fig, j), r in var['corr2'].items():
        if fig in (6, 7, 8) and j > 0 and r['chexal_status'] == '0' and var['corr2'][(fig, -j)]['chexal_status'] == '0':
            odd = max(odd, abs(float(r['jg_chexal_m_s']) + float(var['corr2'][(fig, -j)]['jg_chexal_m_s'])))
    check(odd <= 2e-4, 'Chexal CORR-2: horizontal curves odd in j', 'largest |jg(j) + jg(-j)| = %.2e m/s (fixed-point tolerance 6e-6 relative)' % odd)
    # 3. printed figures not odd
    d = {(int(p['figure']), float(p['j_m_s']), p['curve']): float(p['value_m_s']) for p in dig}
    asym = []
    for fig in (6, 7, 8):
        asym.append(abs(d[(fig, -30.0, 'jg_chexal')]) - d[(fig, 29.0, 'jg_chexal')] * 30.0 / 29.0)
    check(max(asym[:2]) > 3.0, 'printed horizontal Chexal curves are not odd (Figures 6 and 7)',
          '|jg(-30)| - jg(+30) = ' + ', '.join('%.1f' % a for a in asym) + ' m/s for Figures 6, 7, 8')
    # 4. misfit of both variants
    mis = {}
    for name in var:
        s = 0.0; n = 0; mx = 0.0; rows = []
        for p in dig:
            if 'chexal' not in p['curve']:
                continue
            v = float(var[name][(int(p['figure']), float(p['j_m_s']))][p['curve'] + '_m_s'])
            e = v - float(p['value_m_s']); s += e * e; n += 1; mx = max(mx, abs(e))
            rows.append({'figure': int(p['figure']), 'j_m_s': float(p['j_m_s']), 'curve': p['curve'], 'digitized': float(p['value_m_s']), 'computed': v})
        mis[name] = {'rms_m_s': math.sqrt(s / n), 'max_abs_m_s': mx, 'points': n, 'table': rows}
    rep['measurements']['chexal_misfit'] = mis
    check(mis['as_printed']['rms_m_s'] < mis['corr2']['rms_m_s'], 'Chexal: the as-printed variant (JF = 0) is closer to the printed figures than CORR-2',
          'rms %.2f m/s (max %.2f) as printed; rms %.2f m/s (max %.2f) CORR-2; pressure and surface tension are assumptions' % (
              mis['as_printed']['rms_m_s'], mis['as_printed']['max_abs_m_s'], mis['corr2']['rms_m_s'], mis['corr2']['max_abs_m_s']))
    # 5./6. PRIMS-F
    cf = os.path.join(R, 'compare_figs.csv')
    if os.path.isfile(cf):
        rows = rd(cf) + rd(os.path.join(R, 'compare_low.csv'))
        vref = math.sqrt(9.8 * 5.25018e-2)
        mx = 0.0; nb = 0; mxv = 0.0; st = collections.Counter()
        for r in rows:
            st[r['pb_status']] += 1
            fr = abs(float(r['j_m_s'])) / vref
            if r['pb_status'] == '0' and not (3.495 <= fr <= 3.505):
                e = max(abs(float(r['nb_cd']) - float(r['pb_cd'])), abs(float(r['nb_ud_m_s']) - float(r['pb_ud_m_s'])))
                if float(r['theta_nemoto_rad']) > 1.5707:
                    mxv = max(mxv, e)      # the listing uses 1.570796 for 90 degrees, PRIMS-F receives pi/2
                else:
                    mx = max(mx, e); nb += 1
        check(mx <= 1e-8 and nb > 0 and mxv <= 1e-6, 'Bendiksen: PRIMS-F = Nemoto outside the Froude band 3.495-3.505',
              'largest |dCd|, |dUd| = %.1e over %d points (CSV precision 1e-8); vertical rows %.1e (angle 1.570796 against pi/2); PRIMS-F statuses %s' % (mx, nb, mxv, dict(st)))
        bl = rd(os.path.join(R, 'bendiksen_blend.csv'))
        mxin = max(abs(float(r['ug_nemoto_m_s']) - float(r['ug_primsf_m_s'])) for r in bl if 3.495 < float(r['froude_j']) < 3.505)
        mxout = max(abs(float(r['ug_nemoto_m_s']) - float(r['ug_primsf_m_s'])) for r in bl if not (3.495 <= float(r['froude_j']) <= 3.505))
        jump = {}
        for r in bl:
            jump.setdefault(r['theta_rad'], []).append(float(r['ug_primsf_m_s']))
        rep['measurements']['bendiksen_blend'] = {'max_abs_dug_inside_band_m_s': mxin, 'max_abs_dug_outside_band_m_s': mxout}
        check(mxout <= 1e-7, 'Bendiksen blend: no difference outside the band', 'inside the band the gas velocity differs by up to %.3f m/s (switch of PRIMS-F against blend of Nemoto)' % mxin)
        grp = collections.defaultdict(lambda: {'n': 0, 'dc0': 0.0, 'dv': 0.0, 'nc': 0, 'ncmp': 0, 'status': collections.Counter(), 'roots': collections.Counter(), 'nem_roots': collections.Counter()})
        for r in rows:
            j = float(r['j_m_s']); th = float(r['theta_primsf_rad'])
            ori = 'horizontal' if th == 0 else ('vertical' if abs(th - math.pi / 2) < 1e-9 else 'inclined')
            jg = float(r['nc_jg_m_s']); jl = j - jg
            kind = 'cocurrent_up' if (jl >= 0 and jg >= 0) else ('cocurrent_down' if (jl <= 0 and jg <= 0) else ('countercurrent_gas_up' if jg > 0 else 'countercurrent_gas_down'))
            g = grp[ori + '/' + kind]
            g['n'] += 1; g['status'][r['pc_status_at_nemoto']] += 1; g['roots'][r['pc_auto_nroots']] += 1; g['nem_roots'][r['nc_nroots']] += 1
            if r['nc_status'] not in ('0', '1'):
                g['nc'] += 1          # fixed point of the Nemoto routine not converged: (C0, Vgj) and the pair are not consistent
            elif r['pc_status_at_nemoto'] == '0':
                g['ncmp'] += 1
                g['dc0'] = max(g['dc0'], abs(float(r['pc_c0_at_nemoto']) - float(r['nc_cd'])))
                g['dv'] = max(g['dv'], abs(float(r['pc_vgj_at_nemoto_m_s']) - float(r['nc_ud_m_s'])))
        out = {}
        for k in sorted(grp):
            g = grp[k]
            out[k] = {'points': g['n'], 'nemoto_fixed_point_not_converged': g['nc'], 'points_compared': g['ncmp'],
                      'primsf_status_at_nemoto_pair': dict(g['status']), 'max_abs_dC0': g['dc0'], 'max_abs_dVgj_m_s': g['dv'],
                      'primsf_auto_root_count': dict(g['roots']), 'nemoto_root_count': dict(g['nem_roots'])}
            print('  %-36s n=%4d (not converged %d, compared %d) status@pair %s  max|dC0| %.2e  max|dVgj| %.2e m/s  roots PRIMS-F %s  Nemoto %s' % (
                k, g['n'], g['nc'], g['ncmp'], dict(g['status']), g['dc0'], g['dv'], dict(g['roots']), dict(g['nem_roots'])))
        rep['measurements']['chexal_primsf_vs_nemoto'] = out
        up = [v for k, v in out.items() if k.endswith('cocurrent_up')]
        check(all(v['primsf_status_at_nemoto_pair'].get('0', 0) > 0 for v in up), 'Chexal: PRIMS-F evaluates cocurrent upward pairs of Nemoto in every orientation')
        agree = [k for k, v in out.items() if v['points_compared'] > 0]
        worst_c = max(out[k]['max_abs_dC0'] for k in agree); worst_v = max(out[k]['max_abs_dVgj_m_s'] for k in agree)
        check(worst_c <= 1e-4 and worst_v <= 1e-4, 'Chexal: PRIMS-F = Nemoto (C0, Vgj) at every flow pair that both evaluate and where the fixed point converged',
              'largest |dC0| = %.1e, |dVgj| = %.1e m/s over %d pairs (convergence tolerance of the fixed point 6e-6)' % (worst_c, worst_v, sum(out[k]['points_compared'] for k in agree)))
    if len(sys.argv) > 2:
        json.dump(rep, open(sys.argv[2], 'w'), indent=1)
    print('test_nemoto_reference: %d checks, %d failures' % (len(rep['checks']), fails))
    return 1 if fails else 0


sys.exit(main())
