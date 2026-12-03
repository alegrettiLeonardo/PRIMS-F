#!/usr/bin/env python3
"""R27.7 five-regime validation matrix + confusion matrices from the frozen classifier outputs.

usage: r277_matrix5.py BBN_CASES.csv OUT_DIR SPEC.json
SPEC.json = {"configurations": [{"name": ..., "classifier_json": ..., "run_prefix": "M26_" | "V5_" ...,
             "closure": ..., "junction": ..., "mesh": ..., "integrator": ..., "initialization": ...}, ...]}
Every one of the 54 BBN 2010 cases appears in every configuration; cases without a run are NOT_RUN.
RUN_STATUS (COMPLETED / FAIL / RUNNING / NOT_RUN) is never a regime; the confusion matrix counts only COMPLETED runs
and reports the others in separate columns.
"""
import csv, json, os, sys

REG = ['STABLE', 'OSC', 'SS1', 'SS2', 'SS3']
SIM = REG + ['INDETERMINATE']
RS = ['FAIL', 'RUNNING', 'NOT_RUN']


def main(bbn, out, spec):
    cases = list(csv.DictReader(open(bbn)))
    spec = json.load(open(spec))
    rows, conf = [], {}
    for cfg in spec['configurations']:
        res = {}
        for x in json.load(open(cfg['classifier_json']))['results']:
            cid = x['run'][len(cfg['run_prefix']):][:5]
            if x['run'].startswith(cfg['run_prefix']):
                res[cid] = x
        for cid, run in cfg.get('extensions', {}).items():
            # an exact-restart extension of the same run (same deck, binary and options) replaces the shorter run
            for x in json.load(open(cfg['classifier_json']))['results']:
                if x['run'] == run:
                    res[cid] = x
        cm = {e: {s: 0 for s in SIM + RS} for e in REG}
        for c in cases:
            x = res.get(c['CASE_ID'])
            st = x.get('RUN_STATUS', 'NOT_RUN') if x else 'NOT_RUN'
            sim = x.get('SIMULATED_REGIME', 'NONE') if x else 'NONE'
            e = c['EXP_REGIME_5']
            if st == 'COMPLETED':
                cm[e][sim] += 1
                agree = 'MATCH' if sim == e else ('NOT_VERIFIED' if sim == 'INDETERMINATE' else 'MISMATCH')
            else:
                cm[e][st] += 1; agree = 'NOT_VERIFIED'
            cons = 'NOT_EVALUATED'
            rows.append(dict(CONFIGURATION=cfg['name'], CASE_ID=c['CASE_ID'], EXPERIMENTAL_REGIME=e,
                             EXPERIMENTAL_TYPE=c['EXP_TYPE'], SIMULATED_REGIME=sim if st == 'COMPLETED' else 'NONE',
                             PRE_STOP_BEHAVIOUR=(x or {}).get('pre_stop_behaviour', ''),
                             CLOSURE=cfg['closure'], JUNCTION=cfg['junction'], MESH=cfg['mesh'],
                             INTEGRATOR=cfg['integrator'], INITIALIZATION=cfg['initialization'], RUN_STATUS=st,
                             T_END_S=f"{(x or {}).get('t_end_s', 0):.1f}",
                             CONVERGENCE=cfg.get('convergence', 'NOT_DEMONSTRATED_FOR_THIS_CASE'),
                             CONSERVATION=cons, PHYSICAL_AGREEMENT=agree,
                             T_SIM_S=f"{x['T_mean']:.2f}" if x and x.get('T_mean') == x.get('T_mean') and 'T_mean' in x else '',
                             T_EXP_S=c['T_EXP_S'],
                             EVIDENCE=f"{cfg['classifier_json']}#{(x or {}).get('run', '')}",
                             REASON=(x or {}).get('reason', '')))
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
        print(f"{n}: completed {done}/54, regime match {ok}/{done}; " +
              ' '.join(f"{e}:{cm[e][e]}/{sum(cm[e][s] for s in SIM)}" for e in REG))


if __name__ == '__main__':
    main(*sys.argv[1:4])
