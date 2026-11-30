"""R24 P0.1: freeze R23_SS1_BASELINE (configuration record, no new run).

Collects, with hashes: code/docs commits, binary SHA256 and toolchain, option sets (isothermal R23, historical
barotropic R22 robust + RESTART, FLUX fixture options), initial-state fixtures, BBN deck bodies, tabulated boundary
tables of R23, manifests of the reference runs that support the R23 numbers, R23 regression summary.
usage: p01_baseline.py WORKTREE RESULTS OUT_JSON
"""
import hashlib, json, os, subprocess, sys

W, RES, OUT = sys.argv[1:4]
B = os.path.join(W, 'validation/diagnostics/ss1_mesh_20261123/baselines')
R23 = os.path.join(RES, 'r23')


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


def overrides(name):
    return [l.strip() for l in open(os.path.join(B, name + '.overrides')) if l.strip() and not l.startswith('#')]


rec = {'name': 'R23_SS1_BASELINE', 'frozen_utc': '2026-11-27', 'case': 'SS1 = case 2 of Table 3, Balino, Burr & Nemoto (2010); data of Wordsworth et al. (1998)',
       'commits': {'code': sh('git rev-parse 33bece6', W), 'docs_evidence': sh('git rev-parse ba19070', W), 'main_untouched': sh('git rev-parse main', W)},
       'binary': {'prims_f_r23_final': sha(os.path.join(RES, 'bin/prims_f_r23_final')), 'built_from': '33bece6 (rebuilt from HEAD in R23: identical)',
                  'prims_f_r23e': sha(os.path.join(RES, 'bin/prims_f_r23e'))},
       'toolchain': {'gfortran': sh('gfortran --version | head -1'),
                     'compiler_in_binary': sh("strings -a %s | grep -m1 'GCC: ('" % os.path.join(RES, 'bin/prims_f_r23_final')),
                     'lapack': sh("ldd %s | grep -E 'lapack|blas' | tr -s ' '" % os.path.join(RES, 'bin/prims_f_r23_final')).splitlines()},
       'option_sets': {
           'isothermal_reference (Burr EOS)': {'file': 'BURR_ISOTHERMAL_SS1_R23.overrides', 'sha256': sha(os.path.join(B, 'BURR_ISOTHERMAL_SS1_R23.overrides')), 'options': overrides('BURR_ISOTHERMAL_SS1_R23')},
           'historical (dissertation barotropic EOS)': {'file': 'R22_SS1_ROBUST.overrides + bdf2_remap_history=RESTART', 'sha256': sha(os.path.join(B, 'R22_SS1_ROBUST.overrides')),
                                                         'options': overrides('R22_SS1_ROBUST') + ["bdf2_remap_history='RESTART'"]},
           'FLUX residual fixture (R23 P1.1)': {'options': ["gas_residual_scale='FLUX_FROZEN'", "gas_flux_jacobian='EXACT'", "newton_linear_scaling='EQUILIBRATED'", "eigen_gas_row='STRUCTURED'"],
                                                'deck': 'r23/decks/P11V_FEE_SGR.nml', 'status': 'stops at 66.567 s (9625 after 3625 rejections), R24 P1.1'},
           'time schemes': {'BE': 'default', 'BDF2': ["time_scheme='BDF2'", "bdf2_admissibility='HISTORY'", "bdf2_remap_history='RESTART'"]},
           'MUSCL': ["spatial_reconstruction='MUSCL'", "muscl_limiter='VANLEER'"],
           'tabulated boundaries (R23)': ["inlet_gas_table='<csv s,kg/s>'", "separator_pressure_table='<csv s,Pa>'"]},
       'fixtures': {}, 'decks': {}, 'tables': {}, 'reference_runs': {}}
for f in ('U_ISO_N51_dp250.txt', 'U_BEN_N51_dp250.txt', 'U_BEN_N101_dp250.txt', 'U_BEN_N201_dp250.txt'):
    p = os.path.join(B, 'fixtures', f)
    if os.path.exists(p):
        rec['fixtures'][f] = sha(p)
for d in ('T2_F_dt0.0625', 'BCREF_E_N51', 'DOE_C1_CONST', 'S_E_N201', 'S_G_N201', 'H1_F_N101_RESTART', 'S2_H_N101', 'P13_9621_RESTART', 'P11V_FEE_SGR', 'P11T_FEE_SGR'):
    p = os.path.join(R23, 'decks', d + '.nml')
    if os.path.exists(p):
        b = '\n'.join(body(p)).encode()
        rec['decks'][d] = {'deck_body_sha256': hashlib.sha256(b).hexdigest()}
    m = os.path.join(R23, 'decks', d + '.manifest.json')
    if os.path.exists(m):
        mj = json.load(open(m))
        rec['reference_runs'][d] = {'manifest_sha256': sha(m), 'run_id': mj.get('run_id', mj.get('id')), 'binary_sha256': mj.get('binary_sha256', mj.get('binary', {}).get('sha256') if isinstance(mj.get('binary'), dict) else None)}
        st = os.path.join(R23, 'runs', d, 'run_status.txt')
        if os.path.exists(st):
            kv = dict(l.split('=', 1) for l in open(st).read().splitlines() if '=' in l)
            rec['reference_runs'][d].update({'termination': kv.get('termination_reason'), 'reached_time_s': kv.get('reached_time_s', '').strip()})
for root, _, files in os.walk(os.path.join(R23, 'analysis', 'bc_tables_min437')):
    for f in files:
        rec['tables'][f] = sha(os.path.join(root, f))
rs = os.path.join(R23, 'final_r23', 'summary.txt')
if os.path.exists(rs):
    rec['r23_final_regression_summary_sha256'] = sha(rs)
rec['reproducibility'] = ('R23 final regression (evidence/r23/regression): default outputs bitwise, options R13-R22 bitwise, R18 baseline PASS, '
                          'Euler/BDF2 restart PASS, remap ledger PASS, DOE A/C bitwise vs r21e; binary rebuilt from 33bece6 identical. '
                          'R24 re-verification with the R24 binary: see evidence/r24/regression.')
json.dump(rec, open(OUT, 'w'), indent=1)
print(OUT, 'decks', len(rec['decks']), 'runs', len(rec['reference_runs']), 'tables', len(rec['tables']), 'fixtures', len(rec['fixtures']))
print(json.dumps(rec['reference_runs'], indent=0)[:1500])
