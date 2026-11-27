"""R25 P0.1: freeze R24_SS1_BASELINE (configuration record of the R24 reference results; no new run).

Seven groups as requested: historical EOS, Burr EOS with constant BCs, R23 tabulated BCs, R24 generic equipment,
DOE D1-D4, FLUX/GAS configuration, additional BBN cases. For every reference run: manifest sha256, run uid, git sha of
the binary build, binary sha256 (full), deck sha256 and body sha256, base deck, initial state / restart source,
effective parameters read by the solver (manifest summary), options that differ from the default deck, termination
and reached time; plus the cycle metrics reported in the R24 report (r24_report_metrics below, copied from the R24
analysis files when they exist).
usage: p01_r24_baseline.py WORKTREE RESULTS OUT_JSON
"""
import hashlib, json, os, re, subprocess, sys, glob

W, RES, OUT = sys.argv[1:4]
R23, R24 = os.path.join(RES, 'r23'), os.path.join(RES, 'r24')


def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for c in iter(lambda: f.read(1 << 20), b''):
            h.update(c)
    return h.hexdigest()


def sh(cmd, cwd=None):
    return subprocess.run(cmd, shell=True, cwd=cwd, capture_output=True, text=True).stdout.strip()


def body(p):
    return [l.rstrip() for l in open(p) if l.strip() and not l.lstrip().startswith('!')]


KEYS = ('nodes', 'n_riser', 'dt_max_s', 'time_dim', 'initial_u_file', 'restart_file', 'gas_eos', 'time_scheme',
        'spatial_reconstruction', 'muscl_limiter', 'bdf2_remap_history', 'separator_model', 'separator_volume_m3',
        'separator_liquid_m3', 'separator_level_tau_s', 'separator_downstream_Pa', 'gas_feed_model', 'feed_pressure_Pa',
        'feed_volume_m3', 'gas_flux_positivity', 'gas_flux_bound_speed', 'gas_residual_scale', 'gas_flux_jacobian',
        'newton_linear_scaling', 'eigen_gas_row', 'inlet_gas_table', 'separator_pressure_table', 'closure_riser',
        'junction_front', 'riser_front', 'Ps', 'nPs', 'mug', 'mul', 'jg', 'jl', 'T_gas', 'Tgas')


def deck_params(p):
    d = {}
    for l in body(p):
        for part in re.split(r',\s*(?=[A-Za-z_]+\s*=)', l.strip().rstrip(',')):
            m = re.match(r'\s*([A-Za-z_0-9]+)\s*=\s*(.+?)\s*$', part)
            if m and m.group(1) in KEYS:
                d[m.group(1)] = m.group(2).strip().strip(',')
    return d


def run_record(rnd, rid, decks_dir=None, runs_dir=None):
    dd = decks_dir or os.path.join(RES, rnd, 'decks'); rr = runs_dir or os.path.join(RES, rnd, 'runs')
    mf, dk = os.path.join(dd, rid + '.manifest.json'), os.path.join(dd, rid + '.nml')
    rec = {'round': rnd}
    if os.path.exists(mf):
        m = json.load(open(mf))
        rec.update({'manifest_sha256': sha(mf), 'run_uid': m.get('run_uid'), 'git_sha': m.get('git', {}).get('sha'),
                    'source_dirty': m.get('git', {}).get('source_dirty'), 'binary': os.path.basename(m.get('binary', {}).get('path', '')),
                    'binary_sha256': m.get('binary', {}).get('sha256'), 'deck_sha256': m.get('deck', {}).get('sha256'),
                    'deck_base': m.get('deck', {}).get('base'), 'note': m.get('note'),
                    'solver_read_summary': {k: v for k, v in m.get('summary', {}).items() if k in ('nodes', 'n_riser', 'time_dim', 'dt_max_s', 'tol_res', 'closure_riser', 'flux_scheme', 'use_muscl', 'dissipation_mode', 'newton_jacobian')}})
    if os.path.exists(dk):
        rec['deck_body_sha256'] = hashlib.sha256('\n'.join(body(dk)).encode()).hexdigest()
        rec['deck_params'] = deck_params(dk)
    st = os.path.join(rr, rid, 'run_status.txt')
    if os.path.exists(st):
        kv = dict(l.split('=', 1) for l in open(st, errors='replace').read().splitlines() if '=' in l)
        rec.update({'termination': kv.get('termination_reason'), 'reached_time_s': kv.get('reached_time_s', '').strip()})
    else:
        rec['termination'] = 'NO_RUN_STATUS (killed or running)'
    return rec


G = {
 '1_historical_eos': {'description': 'dissertation barotropic gas EOS (Cg=343 m/s), frozen R18_SS1_BASELINE and R22 robust option set; '
                      're-verified bitwise by the R24 final regression with prims_f_r24_final',
                      'option_files': ['R18_SS1_BASELINE.overrides', 'R22_SS1_ROBUST.overrides'], 'runs': [('r24', x) for x in ('R4w_DEFAULT', 'R4w_SUB17', 'R4w_LIM18', 'R4w_BEN_T30')]},
 '2_burr_constant_bc': {'description': 'Burr isothermal EOS, constant inlet mass flows and separator pressure; reference state BCREF_E_N51 (R23) at 414 s; '
                        'convergence runs of R24 P3', 'option_files': ['BURR_ISOTHERMAL_SS1_R23.overrides'],
                        'runs': [('r23', 'BCREF_E_N51'), ('r23', 'T2_F_dt0.0625'), ('r24', 'T4_E_dt0.015625'), ('r24', 'T4_F_dt0.015625'), ('r24', 'S3_F_N201'), ('r24', 'S3_H_N201'), ('r24', 'P04_9621_EXT')]},
 '3_r23_tabulated_bc': {'description': 'R23 DOE 2x2 with digitized BBN 2010 Fig. 10 inlet gas flow and separator pressure tables (min-437 alignment)',
                        'runs': [('r23', x) for x in ('DOE_C1_CONST', 'DOE_C2_GAS', 'DOE_C3_PS', 'DOE_C4_GAS_PS')]},
 '4_r24_generic_equipment_sensitivity': {'description': 'one-factor sensitivity around D2/D3 (synthetic separator/feed parameters, not fitted)',
                        'runs': [('r24', x) for x in ('S_SEP_TAU0', 'S_SEP_TAU10', 'S_SEP_TAU10_R', 'S_SEP_TAU120', 'S_SEP_V0.1', 'S_SEP_V2', 'S_FEED_PR3.5', 'S_FEED_PR8', 'S_FEED_VOL', 'SM_SEP', 'SM_FEED')]},
 '5_doe_d1_d4': {'description': 'R24 DOE separator (constant/DYNAMIC) x feed (constant/VALVE), from 414 s of BCREF_E_N51, window 600-1414 s',
                 'runs': [('r24', x) for x in ('D1_CONST', 'D2_SEP', 'D3_FEED', 'D4_BOTH')]},
 '6_flux_gas': {'description': "FLUX residual + gas_flux_bound_speed='GAS' (R24 P1.1); G1 A/B on the isothermal baseline",
                'runs': [('r24/p11', x) for x in ('P11W_FLUX_GAS', 'P11W_EXT', 'P11X_FG', 'P11X_FW')] + [('r24', 'G1_BCREF_GAS')]},
 '7_bbn_additional_cases': {'description': 'Balino, Burr & Nemoto (2010) Table 4 cases 8 and 11 (catenary rig of Wordsworth et al. 1998): '
                            'IND_T4C8 = case 8 (Ps 2.69 bar, 17.8 C, jg 0.07, jl 0.29 m/s), IND_T4C11 = case 11; constant BCs, Burr EOS, Euler N51',
                            'runs': [('r24', x) for x in ('IND_T4C8', 'IND_T4C8_R', 'IND_T4C11')]},
}
rec = {'name': 'R24_SS1_BASELINE', 'frozen_utc': '2026-11-27', 'case': 'SS1 = case 2 of Table 3, Balino, Burr & Nemoto (2010); data of Wordsworth et al. (1998), catenary riser',
       'commits': {'equipment': sh('git rev-parse 9046dd2', W), 'gas_bound': sh('git rev-parse 39c461a', W), 'docs_evidence': sh('git rev-parse ce88f12', W), 'main_untouched': sh('git rev-parse main', W)},
       'binaries': {os.path.basename(b): sha(b) for b in sorted(glob.glob(os.path.join(RES, 'bin/prims_f_r24*')))},
       'final_binary': 'prims_f_r24_final (= r24d, rebuilt from 39c461a with a clean tree: identical)',
       'toolchain': {'gfortran': sh('gfortran --version | head -1'), 'lapack': sh("ldd %s | grep -E 'lapack|blas' | tr -s ' '" % os.path.join(RES, 'bin/prims_f_r24_final')).splitlines()},
       'groups': {}}
B = os.path.join(W, 'validation/diagnostics/ss1_mesh_20261123/baselines')
for g, spec in G.items():
    e = {'description': spec['description'], 'runs': {}}
    if 'option_files' in spec:
        e['option_files'] = {f: sha(os.path.join(B, f)) for f in spec['option_files'] if os.path.exists(os.path.join(B, f))}
    for rnd, rid in spec['runs']:
        if rnd == 'r24/p11':
            e['runs'][rid] = run_record('r24', rid, os.path.join(R24, 'analysis/p11/decks'), os.path.join(R24, 'analysis/p11/runs'))
        else:
            e['runs'][rid] = run_record(rnd, rid)
    rec['groups'][g] = e
# R24 report metrics (EXPLORATORY numbers quoted in the report; copied, not recomputed)
rec['r24_report_metrics'] = {
 'D1_CONST': {'T_s': 77.19, 'dPb_p2p_bar': 0.204}, 'D2_SEP': {'T_s': 50.77, 'dPb_p2p_bar': 0.117}, 'D3_FEED': {'T_s': 77.44, 'dPb_p2p_bar': 0.204},
 'D4_BOTH': {'T_s': 50.91, 'dPb_p2p_bar': 0.118}, 'S_SEP_TAU0': {'T_s': 82.54, 'dPb_p2p_bar': 0.296}, 'P11W_FLUX_GAS': {'T_s': 72.79, 'cycles': 5, 'end_s': 650},
 'G1_BCREF_GAS': {'T_s': 78.46, 'vs_T_s': 77.19}, 'S3_H_N201': {'T_s': 78.744}, 'IND_T4C8': {'T_s': 142.21, 'dP_bar': 0.202}, 'IND_T4C11': {'T_s': 146.3, 'dP_bar': 0.291},
 'T_inf_s': '78.8 +- 0.1 (EXPLORATORY, no GCI)'}
for f in ('final_r24/summary.txt', 'final_r24/pytest.log', 'final_r24/unit_tests.log'):
    p = os.path.join(R24, f)
    if os.path.exists(p):
        rec.setdefault('r24_regression_files_sha256', {})[f] = sha(p)
json.dump(rec, open(OUT, 'w'), indent=1)
n = sum(len(v['runs']) for v in rec['groups'].values())
miss = [(g, r) for g, v in rec['groups'].items() for r, x in v['runs'].items() if 'manifest_sha256' not in x]
print(OUT, 'groups', len(rec['groups']), 'runs', n, 'without manifest:', miss)
for g, v in rec['groups'].items():
    print(g, {r: (x.get('binary'), x.get('termination'), x.get('reached_time_s')) for r, x in v['runs'].items()})
