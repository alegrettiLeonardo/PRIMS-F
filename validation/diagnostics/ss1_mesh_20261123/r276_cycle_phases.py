#!/usr/bin/env python3
"""R27.6: severe-slugging cycle phases from a PRIMS-F monitor.csv (diagnostic only, reads outputs).

Phase definitions (Taitel 1986 / Malekzadeh et al. 2012 vocabulary), applied to monitor.csv columns, thresholds are
detection thresholds on outputs, not model parameters:
  riser base blocked      alpha_riser_base < A_BLOCK
  liquid at riser top     alpha_out < A_TOP (riser full of liquid at the outlet cell)
  gas penetration         alpha_riser_base rising through A_PEN after a blocked interval
  blowout                 maximum of jl_out + jg_out after penetration
Classification of one cycle (BBN 2010 / Malekzadeh 2012):
  SS1  blocked base AND liquid reaches the top before gas penetration (slug length >= riser height)
  SS2  blocked base but gas penetrates before the liquid reaches the top
  SS3  no blocked interval (continuous gas through the riser base)

usage: r276_cycle_phases.py monitor.csv [t_start]
"""
import csv
import sys

A_BLOCK = 1.0e-3
A_TOP = 1.0e-2
A_PEN = 0.1


def main():
    path = sys.argv[1]
    t0 = float(sys.argv[2]) if len(sys.argv) > 2 else 0.0
    rows = []
    with open(path, newline='') as fh:
        rd = csv.reader(fh)
        hdr = [h.strip() for h in next(rd)]
        ix = {k: hdr.index(k) for k in ('time_s', 'p_riser_base_Pa', 'alpha_riser_base', 'alpha_out',
                                         'jl_out_m_s', 'jg_out_m_s')}
        for r in rd:
            try:
                v = {k: float(r[i]) for k, i in ix.items()}
            except (ValueError, IndexError):
                continue
            if v['time_s'] >= t0:
                rows.append(v)
    if not rows:
        print('no rows'); return
    t_end = rows[-1]['time_s']
    cycles = []
    state = 'search'
    cur = {}
    for v in rows:
        t, ab, ao = v['time_s'], v['alpha_riser_base'], v['alpha_out']
        if state == 'search':
            if ab < A_BLOCK:
                cur = {'block_start': t, 'top_reached': None, 'pmax': v['p_riser_base_Pa'], 'pmin': v['p_riser_base_Pa']}
                state = 'blocked'
        elif state in ('blocked', 'filling'):
            cur['pmax'] = max(cur['pmax'], v['p_riser_base_Pa'])
            if cur['top_reached'] is None and ao < A_TOP:
                cur['top_reached'] = t
            if ab > A_PEN:
                cur['penetration'] = t
                cur['blow_peak'] = (0.0, t, 0.0, 0.0)
                state = 'blowout'
        elif state == 'blowout':
            jt = v['jl_out_m_s'] + v['jg_out_m_s']
            if jt > cur['blow_peak'][0]:
                cur['blow_peak'] = (jt, t, v['jl_out_m_s'], v['jg_out_m_s'])
            cur['pmin'] = min(cur['pmin'], v['p_riser_base_Pa'])
            if ab < A_BLOCK:
                cur['next_block'] = t
                cycles.append(cur)
                cur = {'block_start': t, 'top_reached': None, 'pmax': v['p_riser_base_Pa'],
                       'pmin': v['p_riser_base_Pa']}
                state = 'blocked'
    print(f'monitor={path} t_start={t0} t_end={t_end:.3f}')
    print('cycle,block_start_s,liquid_at_top_s,penetration_s,blowout_peak_s,jl_peak,jg_at_peak,p_rb_max_bar,'
          'p_rb_min_after_bar,next_block_s,class')
    for k, c in enumerate(cycles, 1):
        cls = 'SS1' if c['top_reached'] is not None and c['top_reached'] < c['penetration'] else 'SS2'
        bp = c['blow_peak']
        print(f"{k},{c['block_start']:.2f},{c['top_reached'] if c['top_reached'] is None else round(c['top_reached'], 2)},"
              f"{c['penetration']:.2f},{bp[1]:.2f},{bp[2]:.3f},{bp[3]:.3f},{c['pmax'] / 1e5:.3f},"
              f"{c['pmin'] / 1e5:.3f},{c['next_block']:.2f},{cls}")
    if state == 'blowout':
        # cycle still open at the end of the run (the run ended during the blowout/fallback phase)
        cls = 'SS1' if cur['top_reached'] is not None and cur['top_reached'] < cur['penetration'] else 'SS2'
        bp = cur['blow_peak']
        print(f"{len(cycles) + 1}(open),{cur['block_start']:.2f},"
              f"{cur['top_reached'] if cur['top_reached'] is None else round(cur['top_reached'], 2)},"
              f"{cur['penetration']:.2f},{bp[1]:.2f},{bp[2]:.3f},{bp[3]:.3f},{cur['pmax'] / 1e5:.3f},"
              f"{cur['pmin'] / 1e5:.3f},-,{cls}")
        cycles.append(cur)
    if len(cycles) >= 2:
        per = [cycles[i + 1]['penetration'] - cycles[i]['penetration'] for i in range(len(cycles) - 1)]
        print('periods_between_penetrations_s=' + ','.join(f'{p:.2f}' for p in per))
    print(f'open_phase_at_end={state}' + (f" since {cur.get('block_start', 0):.2f}" if state != 'search' else ''))
    if not cycles and state == 'search':
        print('no blocked interval detected: SS3-like (continuous gas through the riser base) in this window')


if __name__ == '__main__':
    main()
