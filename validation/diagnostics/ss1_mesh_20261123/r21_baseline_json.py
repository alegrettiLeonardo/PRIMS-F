"""Round 21 P0.2: R20_SS1_BASELINE.json (frozen option set of round 20, reference runs of round 21)."""
import hashlib, json, os, re, subprocess, sys
W = os.path.expanduser('~/Documentos/PRIMS-F-ss1-mesh-20261123'); D = W + '/validation/diagnostics/ss1_mesh_20261123'
RES = os.path.expanduser('~/Documentos/PRIMS-F-ss1-mesh-results-20261123'); Q = RES + '/r21'
def sha(p):
    return hashlib.sha256(open(p, 'rb').read()).hexdigest()
r19 = json.load(open(D + '/baselines/R19_SS1_BASELINE.json'))
opts = [l.strip() for l in open(D + '/baselines/R20_SS1_BASELINE.overrides') if l.strip() and not l.startswith('#')]
def st(run):
    s = {}
    for l in open(os.path.join(Q, 'runs', run, 'run_status.txt')):
        if '=' in l:
            a, b = l.split('=', 1); s[a.strip()] = b.strip()
    return s
doe = json.load(open(Q + '/analysis/doe/doe_N51.json'))
def ref(lab, run, role):
    r = doe['runs'][lab]; s = st(run); ev = r['effect_values']
    return {'run': run, 'campaign': 'r21', 'binary': 'prims_f_r21e', 'role': role, 'N': 51, 'dt_max_s': 0.0625, 'time_s': 800.0,
            'status': s.get('status'), 'termination_reason': s.get('termination_reason'), 'accepted_steps': int(s['accepted_steps']),
            'established_cycles_at_end': r['established_cycles_at_end'],
            'period_s': round(ev['period_s']['mean'], 4), 'p_in_amplitude_bar': round(ev['p_in_amplitude_bar']['mean'], 5),
            'x_max_m': round(ev['x_max_m']['mean'], 4), 'checkpoint_sha256': sha(os.path.join(Q, 'runs', run, 'checkpoint.dat')),
            'monitor_sha256': sha(os.path.join(Q, 'runs', run, 'monitor.csv'))}
comp = subprocess.run(['strings', RES + '/bin/prims_f_r21e'], capture_output=True, text=True).stdout
gcc = sorted({l for l in comp.splitlines() if l.startswith('GCC: (')})
out = {
 'name': 'R20_SS1_BASELINE', 'frozen_utc': '2026-11-25',
 'case': r19['case'],
 'options': opts, 'options_file': 'R20_SS1_BASELINE.overrides (R19_SS1_BASELINE + the three round-20 corrections)',
 'preserved': r19['preserved'] + ['gas_eos BAROTROPIC, Cg_fixed = 343 m/s (dissertation profile; Burr uses the isothermal ideal gas, see round-21 report section 2.2)'],
 'source': {'overrides_commit': 'e741697', 'solver_default_path': '8d6f115 (round 20); the round-21 binaries reproduce it bit for bit with these options'},
 'binaries': {'prims_f_r20g = prims_f_r20_final (round 20, rebuilt identical)': sha(RES + '/bin/prims_f_r20g'),
              'prims_f_r21e (round-21 DOE, refinement)': sha(RES + '/bin/prims_f_r21e'),
              'prims_f_r21g (round-21 diagnostics, restart, EOS sensitivity)': sha(RES + '/bin/prims_f_r21g')},
 'toolchain': dict(r19['toolchain'], compiler_in_binary=gcc),
 'tolerances_and_parameters_of_the_effective_N51_deck': dict(r19['tolerances_and_parameters_of_the_effective_N51_deck'], dt_max_s='0.125 in the deck; 0.0625 in the round-21 reference runs', checkpoint_interval_s=20.0),
 'decks': {k: r19['decks'][k] for k in ('N51', 'N101')},
 'run_script': 'run_r20_baseline.sh (BIN, RUNS, DECKS, BASE in the environment)',
 'reference_runs': [ref('A', 'DOE_A_N51', 'R20 baseline, backward Euler + first-order Roe (DOE point A)'),
                    ref('B', 'DOE_B_N51', 'R20 baseline + BDF2 (HISTORY) (DOE point B)'),
                    ref('C', 'DOE_C_N51', 'R20 baseline + MUSCL van Leer (DOE point C)'),
                    ref('D', 'DOE_D_N51', 'R20 baseline + BDF2 + MUSCL (DOE point D)')],
 'failure_fixtures': [
   {'run': 'TR_B_N51_dt0.125', 'campaign': 'r21', 'binary': 'prims_f_r21e', 'role': 'BDF2, dt_max 0.125 s: status 9623 at 28.398 s (junction liquid-bridge solve 1623 at the accepted state, pipe front at phi = 8.9e-5 in the last pipe cell)'},
   {'run': 'DOE_B_N101', 'campaign': 'r21', 'binary': 'prims_f_r21e', 'role': 'BDF2, N101, dt_max 0.0625 s: status 3133 at 113.84 s (outlet reverse flow after the riser head left the top; BC data required)'}],
 'note': 'The round-21 reference runs start from fixtures/U_BEN_N51_dp250.txt with dt_max_s=0.0625, time_dim=800, global_balance, restart_write LAST, checkpoint_interval_s=20.'}
json.dump(out, open(D + '/baselines/R20_SS1_BASELINE.json', 'w'), indent=1)
print('written', D + '/baselines/R20_SS1_BASELINE.json')
