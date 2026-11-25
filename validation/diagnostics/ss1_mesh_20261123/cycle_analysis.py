"""Round 18: severe-slugging cycles of a run with the tracked pipe front.

usage: cycle_analysis.py OUT.json OUT.png RUNS_DIR LABEL=RUN_ID ...

From front.csv (events of the tracked front) and monitor.csv:
  * cycles delimited by consecutive formations of the seal (event 1); period of each cycle;
  * per cycle: sealed time (formation -> disappearance), maximum liquid penetration x of the
    front, extremes and amplitude of the pressure at the end of the pipe and at the riser base;
  * mass balance of the run, limiter activity, steps and rejections.
Reference (Balino, Burr & Nemoto 2010, Table 3, case 2 = experiment of Taitel et al.):
  period 85.6 s (experiment), 80.4 s (published model); the comparison is reported, never fitted.
"""
import sys, csv, json, os

COL = ['#2a78d6', '#eb6834', '#1baf8f', '#eda200', '#e87ba9', '#4b3fb8']
INK = '#52514e'
REF = {'period_experiment_s': 85.6, 'period_model_BBN2010_s': 80.4, 'amplitude_experiment_bar': 0.51,
       'amplitude_model_BBN2010_bar': 0.22, 'x_max_model_BBN2010_m': 2.92}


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


def analyse(rdir):
    h, F = rd(os.path.join(rdir, 'front.csv'))
    c = lambda n: [r[h.index(n)] for r in F]
    t, ev, x = c('time_s'), c('event'), c('front_position_m')
    hm, M = rd(os.path.join(rdir, 'monitor.csv'))
    m = lambda n: [r[hm.index(n)] for r in M]
    tm, pp, pb = m('time_s'), m('p_pipe_end_Pa'), m('p_riser_base_Pa')
    form = [t[i] for i in range(len(t)) if ev[i] == 1]
    van = [t[i] for i in range(len(t)) if ev[i] == 4]
    cyc = []
    for k in range(len(form) - 1):
        a, b = form[k], form[k + 1]
        xs = [x[i] for i in range(len(t)) if a <= t[i] < b]
        ps = [pp[i] for i in range(len(tm)) if a <= tm[i] < b]
        bs = [pb[i] for i in range(len(tm)) if a <= tm[i] < b]
        v = [q for q in van if a < q < b]
        cyc.append({'t_seal_s': a, 'period_s': b - a, 'sealed_s': (v[0] - a) if v else None, 'x_max_m': max(xs) if xs else None,
                    'p_pipe_end_min_Pa': min(ps), 'p_pipe_end_max_Pa': max(ps), 'p_pipe_end_amplitude_bar': (max(ps) - min(ps)) / 1e5,
                    'p_riser_base_amplitude_bar': (max(bs) - min(bs)) / 1e5})
    out = {'formations': len(form), 'disappearances': len(van), 'cycles': cyc, 'time_end_s': tm[-1]}
    if cyc:
        last = cyc[-min(3, len(cyc)):]
        out['last_cycles_mean'] = {q: sum(z[q] for z in last) / len(last) for q in ['period_s', 'sealed_s', 'x_max_m', 'p_pipe_end_amplitude_bar', 'p_riser_base_amplitude_bar'] if all(z[q] is not None for z in last)}
        out['last_cycles_count'] = len(last)
        if len(cyc) >= 2:
            out['period_change_last_two_s'] = cyc[-1]['period_s'] - cyc[-2]['period_s']
    out['mass_balance_max_abs_kg'] = {'liquid': max(abs(v) for v in m('balance_l_kg')), 'gas': max(abs(v) for v in m('balance_g_kg'))}
    st = {}
    for l in open(os.path.join(rdir, 'run_status.txt')):
        if '=' in l:
            a, b = l.split('=', 1); st[a.strip()] = b.strip()
    out['status'] = {q: st.get(q) for q in ['termination_reason', 'reached_time_s', 'accepted_steps', 'rejected_steps', 'wall_seconds', 'front_formed',
                                             'front_crossings_upstream', 'front_crossings_downstream', 'front_vanished', 'front_lax_violations',
                                             'front_max_position_m', 'gas_flux_limited_steps', 'gas_flux_min_roe_weight']}
    out['reference'] = REF
    return out, (tm, pp, pb), (t, x)


def main():
    outj, png, runs = sys.argv[1:4]
    items = [a.split('=', 1) for a in sys.argv[4:]]
    res = {}; ser = {}
    for lab, rid in items:
        res[lab], mon, fr = analyse(os.path.join(runs, rid)); res[lab]['run'] = rid; ser[lab] = (mon, fr)
    json.dump(res, open(outj, 'w'), indent=1)
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig, ax = plt.subplots(2, 1, figsize=(10, 6.2), sharex=True)
    for j, (lab, rid) in enumerate(items):
        (tm, pp, pb), (t, x) = ser[lab]
        ax[0].plot(tm, [v / 1e5 for v in pp], color=COL[j % len(COL)], lw=1.4, label=lab)
        ax[1].plot(t, x, color=COL[j % len(COL)], lw=1.4, label=lab)
    ax[0].set_ylabel('pressão no fim do oleoduto (bar)'); ax[1].set_ylabel('distância da frente à junção (m)'); ax[1].set_xlabel('tempo (s)')
    ax[1].axhline(REF['x_max_model_BBN2010_m'], color=INK, lw=0.8, ls='--'); ax[1].text(2, REF['x_max_model_BBN2010_m'] + 0.05, 'x máx. do modelo publicado (2,92 m)', fontsize=8, color=INK)
    for a in ax:
        a.grid(color='#d9d8d4', lw=0.5); a.spines['top'].set_visible(False); a.spines['right'].set_visible(False)
    hh, ll = ax[0].get_legend_handles_labels(); fig.legend(hh, ll, fontsize=8, frameon=False, ncol=4, loc='upper center')
    fig.tight_layout(rect=(0, 0, 1, 0.95)); fig.savefig(png, dpi=130)
    for lab, _ in items:
        r = res[lab]; lc = r.get('last_cycles_mean', {})
        print('%-14s end=%s t=%.1f cycles=%d period=%s sealed=%s xmax=%s dP_pipe=%s dP_base=%s bal=%.1e/%.1e steps=%s rej=%s' % (
            lab, r['status']['termination_reason'], r['time_end_s'], len(r['cycles']), ('%.2f' % lc['period_s']) if 'period_s' in lc else '-',
            ('%.2f' % lc['sealed_s']) if 'sealed_s' in lc else '-', ('%.3f' % lc['x_max_m']) if 'x_max_m' in lc else '-',
            ('%.3f' % lc['p_pipe_end_amplitude_bar']) if 'p_pipe_end_amplitude_bar' in lc else '-',
            ('%.3f' % lc['p_riser_base_amplitude_bar']) if 'p_riser_base_amplitude_bar' in lc else '-',
            r['mass_balance_max_abs_kg']['liquid'], r['mass_balance_max_abs_kg']['gas'], r['status']['accepted_steps'], r['status']['rejected_steps']))
        print('    periods:', ' '.join('%.2f' % c['period_s'] for c in r['cycles']), '| xmax:', ' '.join('%.2f' % c['x_max_m'] for c in r['cycles'] if c['x_max_m'] is not None))


main()
