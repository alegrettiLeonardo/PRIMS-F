#!/usr/bin/env python3
"""R27.8 five-regime validation matrix + confusion matrices (P5.9).

usage: r278_matrix5.py BBN_CASES.csv OUT_DIR SPEC.json
SPEC.json = {"run_root": ..., "classifier_dir": ..., "configurations": [{"name", "classifier_jsons": [...],
             "runs": {CASE_ID: [RUN, ROLE]}, "closure", "junction", "mesh", "integrator", "initialization",
             "convergence", "binary"}]}
Differences from r277_matrix5.py (the frozen classifier itself is not touched):
 - RUN_STATUS of a run stopped by the pre-declared COST_STAGNATION guard (OPERATOR_TERMINATED.txt) is FAIL; a run cut
   by the operator for any other reason is INTERRUPTED (never a regime, never a FAIL);
 - CONSERVATION from global_balance.csv: max |cumulative mass residual| / inventory, liquid and gas;
 - ADMISSIBILITY from domain_events.csv (domain_monitor) and, for stops, the documented cause;
 - configurations are never combined: one row per case per configuration, the confusion matrix per configuration.
"""
import csv, json, os, sys

REG = ['STABLE', 'OSC', 'SS1', 'SS2', 'SS3']
SIM = REG + ['INDETERMINATE']
RS = ['FAIL', 'INTERRUPTED', 'NOT_RUN']
S_T = 12.5463


def conservation(d):
    f = os.path.join(d, 'global_balance.csv')
    if not os.path.exists(f):
        return 'NOT_EVALUATED'
    ml = mg = 0.0
    with open(f) as h:
        r = csv.reader(h); hd = [x.strip() for x in next(r)]
        il, ig = hd.index('Ml_residual_cum_kg'), hd.index('Mg_residual_cum_kg')
        jl, jg = hd.index('Ml_after_kg'), hd.index('Mg_after_kg')
        for x in r:
            try:
                ml = max(ml, abs(float(x[il])) / abs(float(x[jl])))
                mg = max(mg, abs(float(x[ig])) / abs(float(x[jg])))
            except (ValueError, IndexError, ZeroDivisionError):
                pass
    tag = 'PASS' if max(ml, mg) < 1e-8 else 'CHECK'
    return f"{tag} max|dMl|/Ml={ml:.1e} max|dMg|/Mg={mg:.1e}"


def admissibility(d, cause):
    f = os.path.join(d, 'domain_events.csv')
    if not os.path.exists(f):
        a = 'DOMAIN_MONITOR_ABSENT'
    elif os.path.getsize(f) == 0:
        a = 'DOMAIN_EVENTS_NOT_FLUSHED (run killed)'
    else:
        ev = [x for x in csv.DictReader(open(f))]
        st = [x for x in ev if x.get('transition', '').strip() == 'START']
        if not ev:
            a = 'NO_DOMAIN_EVENTS'
        else:
            k = {}
            for x in st:
                k[x['event'].strip()] = k.get(x['event'].strip(), 0) + 1
            a = f"DOMAIN_EVENTS {len(st)} START (" + ' '.join(f"{n}:{m}" for n, m in sorted(k.items())) + ')'
    return a + (f'; {cause}' if cause else '')


def main(bbn, out, spec):
    cases = list(csv.DictReader(open(bbn)))
    spec = json.load(open(spec)); root = spec['run_root']
    rows, conf = [], {}
    for cfg in spec['configurations']:
        res = {}
        for j in cfg['classifier_jsons']:
            for x in json.load(open(os.path.join(spec['classifier_dir'], j)))['results']:
                res[x['run']] = (x, j)
        cm = {e: {s: 0 for s in SIM + RS} for e in REG}
        for c in cases:
            run, role = cfg['runs'].get(c['CASE_ID'], [None, 'NOT_RUN'])
            x, j = res.get(run, ({}, '')) if run else ({}, '')
            d = os.path.join(root, run) if run else ''
            st = x.get('RUN_STATUS', 'NOT_RUN') if run else 'NOT_RUN'
            reason = x.get('reason', '')
            cause = cfg.get('stop_causes', {}).get(c['CASE_ID'], '')
            ot = os.path.join(d, 'OPERATOR_TERMINATED.txt') if run else ''
            if run and os.path.exists(ot):
                t = open(ot).read().strip()
                st = 'FAIL' if t.startswith('COST_STAGNATION') else 'INTERRUPTED'
                reason = (t.split(':')[0] + ' at t=%.3f s' % x.get('t_end_s', 0)) + (' | ' + reason if reason else '')
            elif st == 'RUNNING':
                # no run_status and no guard verdict: the run was cut by the operator (documented in stop_causes)
                st = 'INTERRUPTED'
            sim = x.get('SIMULATED_REGIME', 'NONE') if st == 'COMPLETED' else 'NONE'
            e = c['EXP_REGIME_5']
            if st == 'COMPLETED':
                cm[e][sim] += 1
                agree = 'MATCH' if sim == e else ('NOT_VERIFIED' if sim == 'INDETERMINATE' else 'MISMATCH')
            else:
                cm[e][st if st in RS else 'FAIL'] += 1; agree = 'NOT_VERIFIED'
            ls = x.get('L_s_mean')
            rows.append(dict(CONFIGURATION=cfg['name'], CASE_ID=c['CASE_ID'], ROLE=role, EXPERIMENTAL_REGIME=e,
                             EXPERIMENTAL_TYPE=c['EXP_TYPE'], SIMULATED_REGIME=sim,
                             PRE_STOP_BEHAVIOUR=x.get('pre_stop_behaviour', '') or '',
                             CLOSURE=cfg['closure'], JUNCTION=cfg['junction'], MESH=cfg['mesh'],
                             INTEGRATOR=cfg['integrator'], INITIALIZATION=cfg['initialization'], BINARY=cfg['binary'],
                             RUN_ID=run or '', RUN_STATUS=st,
                             T_END_S=f"{x.get('t_end_s', 0):.2f}" if run else '0.0',
                             CONVERGENCE=cfg.get('convergence_by_case', {}).get(c['CASE_ID'], cfg['convergence']),
                             CONSERVATION=conservation(d) if run else 'NOT_EVALUATED',
                             ADMISSIBILITY=admissibility(d, cause) if run else '',
                             PHYSICAL_AGREEMENT=agree,
                             T_SIM_S=f"{x['T_mean']:.2f}" if x.get('T_mean') else '',
                             T_EXP_S=c['T_EXP_S'],
                             R_LS_ST=f"{ls / S_T:.4f}" if ls else '',
                             EVIDENCE=f"r278/classifier/{j}#{run}" if run else '',
                             REASON=reason))
        conf[cfg['name']] = cm
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, 'FIVE_REGIME_VALIDATION_MATRIX.csv'), 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()), lineterminator='\n'); w.writeheader(); w.writerows(rows)
    with open(os.path.join(out, 'FIVE_REGIME_CONFUSION_MATRIX.csv'), 'w', newline='') as f:
        w = csv.writer(f, lineterminator='\n'); w.writerow(['CONFIGURATION', 'EXPERIMENTAL\\SIMULATED'] + SIM + RS + ['TOTAL'])
        for n, cm in conf.items():
            for e in REG:
                w.writerow([n, e] + [cm[e][s] for s in SIM + RS] + [sum(cm[e].values())])
    for n, cm in conf.items():
        ok = sum(cm[e][e] for e in REG); done = sum(cm[e][s] for e in REG for s in SIM)
        run = sum(cm[e][s] for e in REG for s in SIM + ['FAIL', 'INTERRUPTED'])
        print(f"{n}: run {run}, completed {done}, regime match {ok}/{done}; " +
              ' '.join(f"{e}:{cm[e][e]}/{sum(cm[e][s] for s in SIM)}" for e in REG))


if __name__ == '__main__':
    main(*sys.argv[1:4])
