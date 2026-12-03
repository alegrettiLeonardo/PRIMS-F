#!/usr/bin/env python3
"""R27.8 classifier sensitivity audit (P5.8). PRE-REGISTERED: the perturbation set PERT and the verdict rule are
fixed in CLASSIFIER_SENSITIVITY.md section 2 before the R27.8 five-regime runs (q11/q12) were inspected.

The frozen classifier r277_classify5.py (CRIT sha256 49f92667...) is imported unchanged; each perturbation patches a
deep copy of CRIT (or the monitor table) inside this process only. The frozen labels are always reported next to
the perturbed ones; a perturbed label never replaces the frozen one.

usage: r278_cls_sens.py OUT.json RUN_DIR [RUN_DIR ...]
"""
import copy, json, os, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'r277', 'tools'))
import r277_classify5 as C  # noqa: E402

FROZEN = copy.deepcopy(C.CRIT)
FROZEN_HASH = C.crit_hash()

# id -> (family, CRIT overrides, table transform). Fixed before observation (see CLASSIFIER_SENSITIVITY.md).
PERT = {
    'S1a_block_eps_1e-5': ('threshold', dict(block_eps=1e-5), None),
    'S1b_block_eps_1e-3': ('threshold', dict(block_eps=1e-3), None),
    'S2a_block_min_half': ('threshold', dict(block_min_frac=0.005, block_min_s=0.5), None),
    'S2b_block_min_double': ('threshold', dict(block_min_frac=0.02, block_min_s=2.0), None),
    'S3a_stable_pp_0.0025': ('threshold', dict(stable_pp_bar=0.0025), None),
    'S3b_stable_pp_0.010': ('threshold', dict(stable_pp_bar=0.010), None),
    'S4a_blowdown_0.20': ('threshold', dict(blowdown_frac=0.20), None),
    'S4b_blowdown_0.40': ('threshold', dict(blowdown_frac=0.40), None),
    'S5a_n_sig_4': ('threshold', dict(n_sig=4), None),
    'S5b_n_sig_6': ('threshold', dict(n_sig=6), None),
    'S6a_sustain_0.3': ('threshold', dict(sustain_ratio=0.3), None),
    'S6b_sustain_0.7': ('threshold', dict(sustain_ratio=0.7), None),
    'S7a_window_late': ('window', dict(window_start_frac=0.5, window_start_min_s=300.0), None),
    'S7b_window_short_tail': ('window', {}, 'drop_last_25pct_after_window'),
    'S8a_output_every_2nd': ('measurement', {}, 'decimate2'),
    'S8b_output_every_4th': ('measurement', {}, 'decimate4'),
    'S9_two_sided_blocking': ('measurement', {}, 'abs_gas_base'),
    'S10_noise': ('measurement', {}, 'noise'),
}
MEASUREMENT = ('S1a_block_eps_1e-5', 'S1b_block_eps_1e-3', 'S8a_output_every_2nd', 'S8b_output_every_4th',
               'S9_two_sided_blocking', 'S10_noise')


def make_table(transform):
    orig = C.table

    def tab(d, name):
        h, m = orig(d, name)
        if name != 'monitor.csv' or transform is None or len(m) == 0:
            return h, m
        c = {k: i for i, k in enumerate(h)}
        m = m.copy()
        if transform == 'decimate2':
            m = m[::2]
        elif transform == 'decimate4':
            m = m[::4]
        elif transform == 'abs_gas_base':
            # two-sided: blocked only if |mdot_g_base| <= block_eps * mean inlet; a strongly reversed gas flow is then
            # NOT blocking. Implemented by feeding |mdot_g_base| to the unchanged one-sided test.
            col = c['mdot_g_base_kg_s']
            neg = m[:, col] < 0
            m[neg, col] = np.abs(m[neg, col])
        elif transform == 'noise':
            rng = np.random.default_rng(20261203)
            m[:, c['p_riser_base_Pa']] += rng.normal(0.0, 1e-4 * 1e5, len(m))   # sigma 1e-4 bar
            g = m[:, c['mdot_g_base_kg_s']]
            m[:, c['mdot_g_base_kg_s']] = g * (1.0 + rng.normal(0.0, 1e-3, len(m)))
        elif transform == 'drop_last_25pct_after_window':
            t = m[:, c['time_s']]
            t0 = max(FROZEN['window_start_frac'] * t[-1], FROZEN['window_start_min_s'])
            keep = t <= t[-1] - 0.25 * (t[-1] - t0)
            m = m[keep]
        return h, m
    return tab, orig


def run_one(d, over, transform):
    C.CRIT.clear(); C.CRIT.update(copy.deepcopy(FROZEN)); C.CRIT.update(over)
    tab, orig = make_table(transform)
    C.table = tab
    try:
        r = C.classify(d)
    finally:
        C.table = orig
        C.CRIT.clear(); C.CRIT.update(copy.deepcopy(FROZEN))
    lab = r.get('SIMULATED_REGIME') if r.get('RUN_STATUS') == 'COMPLETED' else 'pre:' + str(r.get('pre_stop_behaviour'))
    return lab, r.get('L_s_mean'), r.get('riser_liquid_lost_frac_mean'), r.get('n_cycles')


def neg_gas_audit(d):
    h, m = C.table(d, 'monitor.csv')
    c = {k: i for i, k in enumerate(h)}
    t = m[:, c['time_s']]; g = m[:, c['mdot_g_base_kg_s']]; gin = np.nanmean(m[:, c['mdot_g_in_kg_s']])
    dt = np.diff(t, append=t[-1])
    blocked = g <= FROZEN['block_eps'] * gin
    return dict(t_blocked_s=float(dt[blocked].sum()), t_negative_gas_s=float(dt[g < 0].sum()),
                t_negative_below_minus_eps_s=float(dt[g < -FROZEN['block_eps'] * gin].sum()),
                min_mdot_g_base=float(np.nanmin(g)), mean_mdot_g_in=float(gin))


if __name__ == '__main__':
    assert FROZEN_HASH.startswith('49f92667'), FROZEN_HASH
    out = sys.argv[1]; rows = []
    for d in sys.argv[2:]:
        base = run_one(d, {}, None)
        row = dict(run=os.path.basename(d.rstrip('/')), frozen=base[0], L_s=base[1], blowdown=base[2], cycles=base[3],
                   neg_gas=neg_gas_audit(d), pert={})
        for k, (fam, over, tr) in PERT.items():
            lab = run_one(d, over, tr)
            row['pert'][k] = dict(family=fam, label=lab[0], changed=lab[0] != base[0], L_s=lab[1], blowdown=lab[2],
                                  cycles=lab[3])
        rows.append(row)
        ch = [k for k, v in row['pert'].items() if v['changed']]
        print(f"{row['run']:<24} frozen {base[0]:<16} changed by: {','.join(ch) if ch else '-'}")
    json.dump(dict(frozen_crit_sha256=FROZEN_HASH, perturbations={k: [v[0], v[1], v[2]] for k, v in PERT.items()},
                   measurement_family=MEASUREMENT, results=rows), open(out, 'w'), indent=1, default=float)
