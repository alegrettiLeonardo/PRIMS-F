"""Round 22 P0.1/P0.5: R21_SS1_BASELINE.json and BURR_ISOTHERMAL_SS1_BASELINE.json (frozen configurations with the
reference runs of the 2^3 design of round 22 and their reproduction of the round-21 runs).

usage: r22_baseline_json.py DOE23.json R22_RUNS_DIR R21_RUNS_DIR BINARY [BINARY ...]
"""
import hashlib, json, os, subprocess, sys

W = os.path.expanduser('~/Documentos/PRIMS-F-ss1-mesh-20261123'); D = W + '/validation/diagnostics/ss1_mesh_20261123'
B = D + '/baselines'


def sha(p):
    return hashlib.sha256(open(p, 'rb').read()).hexdigest() if os.path.isfile(p) else None


def kv(path):
    s = {}
    if os.path.isfile(path):
        for l in open(path):
            if '=' in l:
                a, b = l.split('=', 1); s[a.strip()] = b.strip()
    return s


def main():
    doe = json.load(open(sys.argv[1])); r22, r21 = sys.argv[2], sys.argv[3]; bins = sys.argv[4:]
    r20 = json.load(open(B + '/R20_SS1_BASELINE.json'))
    comp = subprocess.run(['strings', bins[-1]], capture_output=True, text=True).stdout
    gcc = sorted({l for l in comp.splitlines() if l.startswith('GCC: (')})
    role = {'A': 'backward Euler + first-order Roe', 'B': 'BDF2 (HISTORY) + first-order Roe', 'C': 'backward Euler + MUSCL (van Leer)',
            'D': 'BDF2 (HISTORY) + MUSCL (van Leer)'}
    extra = {'A': [], 'B': ["time_scheme='BDF2'", "bdf2_admissibility='HISTORY'"], 'C': ["spatial_reconstruction='MUSCL'", "muscl_limiter='VANLEER'"],
             'D': ["time_scheme='BDF2'", "bdf2_admissibility='HISTORY'", "spatial_reconstruction='MUSCL'", "muscl_limiter='VANLEER'"]}
    r21name = {'A': 'DOE_A_N51', 'B': 'DOE_B_N51', 'C': 'DOE_C_N51', 'D': 'DOE_D_N51'}

    def ref(lab, base):
        if lab not in doe['runs']:
            return {'label': lab, 'missing': True}
        r = doe['runs'][lab]; rd = os.path.join(r22, r['run']); s = kv(os.path.join(rd, 'run_status.txt')); man = {}
        mp = os.path.join(rd, 'MANIFEST.json')
        if os.path.isfile(mp):
            man = json.load(open(mp))
        e = {'label': lab, 'run': r['run'], 'campaign': 'r22', 'role': role[base], 'extra_overrides': extra[base], 'N': 51, 'dt_max_s': 0.0625, 'time_s': 800.0,
             'binary_sha256': man.get('binary', {}).get('sha256'), 'code_sha': man.get('git', {}).get('sha'), 'deck_sha256': man.get('deck', {}).get('sha256'),
             'status': s.get('status'), 'termination_reason': s.get('termination_reason'), 'accepted_steps': r['accepted_steps'], 'rejected_steps': r['rejected_steps'],
             'established_cycles_at_end': r['established_cycles_at_end'], 'cpu_seconds': r['cpu_seconds'],
             'period_s': r['responses'].get('period_s'), 'p_in_amplitude_bar': r['responses'].get('p_in_amplitude_bar'),
             'p_riser_base_amplitude_bar': r['responses'].get('p_riser_base_amplitude_bar'), 'x_max_m': r['responses'].get('x_max_m'),
             'alpha_max': r['responses'].get('alpha_max'), 'froude_max': r['responses'].get('froude_max'),
             'mass_balance_max_abs_kg': r.get('mass_balance_max_abs_kg'), 'poincare_return_last': r.get('poincare_return_last'),
             'checkpoint_sha256': sha(os.path.join(rd, 'checkpoint.dat')), 'monitor_sha256': sha(os.path.join(rd, 'monitor.csv'))}
        if lab in r21name:
            o = os.path.join(r21, r21name[lab])
            cmp = {f: (sha(os.path.join(o, f)) == sha(os.path.join(rd, f))) for f in ('monitor.csv', 'checkpoint.dat', 'front.csv', 'riser_front.csv', 'conservation.csv', 'global_balance.csv',
                                                                                   'fields.csv', 'boundary_conditions.csv', 'junction_transmission.csv', 'gas_flux_limiter.csv', 'restart.dat')}

            def steps12(p):   # steps.csv without its three CPU / wall-time columns
                return hashlib.sha256('\n'.join(','.join(l.split(',')[:12]) for l in open(p).read().split('\n')).encode()).hexdigest()
            cmp['steps.csv (columns 1-12, without CPU/wall times)'] = steps12(os.path.join(o, 'steps.csv')) == steps12(os.path.join(rd, 'steps.csv'))
            e['reproduces_round21_run'] = {'run': r21name[lab], 'binary': 'prims_f_r21e', 'bitwise_identical': cmp, 'all_identical': all(cmp.values())}
        return e

    common = {'case': r20['case'], 'frozen_utc': '2026-11-26', 'toolchain': dict(r20['toolchain'], compiler_in_binary=gcc),
              'binaries': {os.path.basename(b): sha(b) for b in bins},
              'tolerances_and_parameters_of_the_effective_N51_deck': dict(r20['tolerances_and_parameters_of_the_effective_N51_deck'], dt_max_s='0.0625 in the reference runs', checkpoint_interval_s=20.0),
              'run_script': 'run_baseline.sh NAME RUN_ID WALL_S [extra overrides] (BIN, RUNS, DECKS, BASE in the environment)',
              'numerics': {'time': 'backward Euler (default) or BDF2 with bdf2_admissibility=HISTORY (fallback to backward Euler logged in bdf2_history.csv)',
                           'space': 'first-order Roe (default) or MUSCL on regular faces (junction and tracked cells first order)',
                           'fronts': "SUBCELL/ALE pipe front with complete Rankine-Hugoniot; tracked riser gas head (HEAD) with TRACE outlet, NO_LIQUID dissolution, FIXED_POINT start",
                           'storage': "u1_storage='DELTA', junction_seal_ijac_u2='PRESSURE'", 'newton': "LAGGED dissipation, ASSEMBLED Jacobian, tol_res=1e-10 (COUPLED/SPLIT only in regressions)",
                           'gas_flux': "gas_flux_positivity='LIMITED', newton_gas_update='EXPONENTIAL', boundary_jacobian_u2='FORWARD'",
                           'restart': "restart_write='LAST' in the reference runs (format 3 with the BDF2 history)"},
              'boundaries': {'inlet': 'prescribed phase mass flows (liquid_resolved = gas_resolved = MASS)', 'outlet': 'prescribed pressure Ps = 208000 Pa abs'},
              'geometry_and_fluids': {'D_m': 0.05254, 'eps_m': 4.6e-5, 'Lp_m': 57.4, 'beta_deg': 2.0, 'X_m': 6.435, 'Z_m': 9.886, 'rho_l0_kg_m3': 997.05, 'P_l0_Pa': 101325.0,
                                      'Cl_m_s': 1498.0, 'mu_l_Pa_s': 0.89e-3, 'mu_g_Pa_s': 1.85e-5, 'G_m_s2': 9.81, 'mdot_l_kg_m2_s': 528.4365, 'mdot_g_kg_m2_s': 0.1324434043053912,
                                      'closure_pipe': 'stratified (1)', 'closure_riser': 'Bendiksen (2)', 'junction': "T1 conservative transmission, LIQUID_BRIDGE seal"}}
    for name, labs, eos, ic in (('R21_SS1_BASELINE', 'ABCD', {'profile': 'THESIS_BAROTROPIC', 'gas_eos': 'BAROTROPIC', 'Cg_fixed_m_s': 343.0, 'dp_drho_m2_s2': 117649.0},
                                 'fixtures/U_BEN_N51_dp250.txt'),
                                ('BURR_ISOTHERMAL_SS1_BASELINE', 'EFGH', {'profile': 'BURR_ISOTHERMAL', 'gas_eos': 'ISOTHERMAL', 'Rg_J_kg_K': 287.0, 'Tgas_K': 293.25, 'dp_drho_m2_s2': 84162.75,
                                                                              'c_isothermal_m_s': 290.10816948166075}, 'fixtures/U_ISO_N51_dp250.txt')):
        opts = [l.strip() for l in open(B + '/%s.overrides' % name) if l.strip() and not l.startswith('#')]
        out = dict(name=name, **common)
        out['gas_equation_of_state'] = eos
        out['options'] = opts; out['options_file'] = name + '.overrides'
        out['deck'] = {'N51': {'deck': 'fixtures/BEN_N51_dt0.125.nml', 'deck_sha256': sha(B + '/fixtures/BEN_N51_dt0.125.nml'),
                               'extra_overrides': 'time_dim=800.0 dt_max_s=0.0625 global_balance=.true. restart_write=LAST checkpoint_interval_s=20.0',
                               'initial_state': ic, 'initial_state_sha256': sha(B + '/' + ic),
                               'initial_state_definition': 'discrete steady state of this EOS (backward Euler, dt = 1e4 s, to 1e5 s) + 250 Pa seed, tanh profile of width 2 m at the junction'}}
        out['reference_runs'] = [ref(l, 'ABCD'['ABCDEFGH'.index(l) % 4]) for l in labs]
        if name.startswith('R21'):
            out['preserved_baselines'] = ['R18_SS1_BASELINE', 'R19_SS1_BASELINE', 'R20_SS1_BASELINE (same option set)']
            out['failure_fixtures_resolved_in_round_22'] = [
                {'run': 'r21/DOE_B_N101', 'status': 3133, 'cause': 'outlet flux of the step in which the riser head leaves (liquid trace for the whole step)', 'option': "riser_head_exit='REMAP'"},
                {'run': 'r21/DOE_D_N101', 'status': 6204, 'cause': 'start of the split secant in the Froude gap of the Bendiksen closure', 'option': "front_split_start='ROBUST'"},
                {'run': 'r21/TR_A_N51_dt0.015625_T40, r21/TR_B_N51_dt0.015625', 'status': 6200, 'cause': 'head reference (junction trace) falls below the gas content of the cell: not a crossing', 'option': "riser_head_dissolve='NO_JUMP'"},
                {'run': 'r21/TR_B_N51_dt0.125', 'status': 9623, 'cause': 'round-off of the gas component of the acoustic eigenvector at U2 = 1.5e-39', 'option': "eigen_gas_row='STRUCTURED'"}]
        else:
            out['equivalence_with_R21_SS1_BASELINE'] = 'same deck, same prescribed phase mass flows, same liquid EOS and options; only dp/drho of the gas and the initial state (steady state of this EOS) differ'
        json.dump(out, open(B + '/%s.json' % name, 'w'), indent=1)
        print('written', name, [(r.get('label'), r.get('period_s'), (r.get('reproduces_round21_run') or {}).get('all_identical')) for r in out['reference_runs']])


main()
