#!/usr/bin/env python3
"""R27.8 P0.4: reconcile the experimental universe (54 cases, BBN 2010 Tables 3-5) with the historical priority
campaign (41 cases, Tables 3-4, R26 case_matrix.json) and the execution records (R26 M26_ runs and R27.7 V5_/C5_ runs,
both classified by the frozen five-regime classifier 49f92667...).

usage: r278_universe.py EVIDENCE_DIR OUT_CSV
RUN_STATUS (COMPLETED / FAIL / RUNNING / NOT_RUN) is never a regime. RUNNING = the run stopped at its horizon or was
interrupted before the frozen classifier could decide (not a failure); FAIL = the solver stopped with an error code.
"""
import csv, json, sys

R26_NOT_RUN = {'T4C08': 'not run in R26: duplicate of a R24 run (R26 report section 6.2)',
               'T4C11': 'not run in R26: duplicate of a R24 run (R26 report section 6.2)'}


def main(ev, out):
    bbn = list(csv.DictReader(open(f'{ev}/r277/BBN2010_EXPERIMENTAL_CASES.csv')))
    m41 = {c['id'].replace('M26_', '') for c in json.load(open(f'{ev}/r26/analysis/case_matrix.json'))}
    hist = {x['run'].replace('M26_', ''): x for x in json.load(open(f'{ev}/r277/classifier/HISTORICAL_R26_M26.json'))['results']
            if x['run'].startswith('M26_')}
    r277 = {}
    for x in json.load(open(f'{ev}/r277/classifier/R277_FIVE_REGIME_RUNS.json'))['results']:
        pre, cid = x['run'].split('_')[0], x['run'].split('_')[1]
        r277.setdefault(cid, []).append(f"{pre}:{x['RUN_STATUS']}:{x['SIMULATED_REGIME']}:{x['t_end_s']:.0f}s")
    rows = []
    for c in bbn:
        cid = c['CASE_ID']
        in41 = cid in m41
        h = hist.get(cid)
        st = h['RUN_STATUS'] if h else 'NOT_RUN'
        if not in41:
            reason = 'Table 5 (P_s ~ 4.1 bar a): outside the R26 priority campaign (Tables 3-4); no deck generated'
        elif not h:
            reason = R26_NOT_RUN.get(cid, 'no R26 record')
        elif st == 'FAIL':
            reason = f"R26 solver stop {h.get('status_code')} at {h.get('t_end_s', 0):.1f} s ({h.get('termination', '')})"
        elif st == 'RUNNING':
            reason = f"R26 run interrupted at {h.get('t_end_s', 0):.1f} s before a classifiable window"
        else:
            reason = ''
        rows.append(dict(CASE_ID=cid, TABLE=c['TABLE'], PS_BAR_A=c['PS_BAR_A'], JG0_M_S=c['JG0_M_S'],
                         JL0_M_S=c['JL0_M_S'], EXP_TYPE=c['EXP_TYPE'], EXPERIMENTAL_REGIME=c['EXP_REGIME_5'],
                         CAMPAIGN_MEMBERSHIP='UNIVERSE_54;PRIORITY_41' if in41 else 'UNIVERSE_54',
                         R277_REPRESENTATIVE='YES' if cid in ('T4C20', 'T3C17', 'T3C02', 'T4C07', 'T3C11') else '',
                         EXECUTION_STATUS=st,
                         R26_SIMULATED_REGIME=h['SIMULATED_REGIME'] if h and st == 'COMPLETED' else 'NONE',
                         R26_T_END_S=f"{h['t_end_s']:.1f}" if h else '',
                         R277_RUNS=';'.join(r277.get(cid, [])),
                         EXCLUSION_REASON=reason))
    with open(out, 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()), lineterminator='\n')
        w.writeheader(); w.writerows(rows)
    n = lambda p: sum(1 for r in rows if p(r))
    reg = ['STABLE', 'OSC', 'SS1', 'SS2', 'SS3']
    for name, sel in (('universe_54', lambda r: True), ('priority_41', lambda r: 'PRIORITY_41' in r['CAMPAIGN_MEMBERSHIP']),
                      ('table5_only', lambda r: r['TABLE'] == '5')):
        print(name, n(sel), {e: n(lambda r: sel(r) and r['EXPERIMENTAL_REGIME'] == e) for e in reg})
    for s in ('COMPLETED', 'FAIL', 'RUNNING', 'NOT_RUN'):
        print('R26', s, n(lambda r: r['EXECUTION_STATUS'] == s))
    print('R26 correctly classified', n(lambda r: r['EXECUTION_STATUS'] == 'COMPLETED' and
                                         r['R26_SIMULATED_REGIME'] == r['EXPERIMENTAL_REGIME']))


if __name__ == '__main__':
    main(*sys.argv[1:3])
