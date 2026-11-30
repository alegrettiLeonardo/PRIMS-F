#!/usr/bin/env python3
"""R26 P0: R25_CATENARY_BASELINE.json = frozen reference for the Catenary V1.0 qualification.
Builds on R24_SS1_BASELINE.json (groups, manifests) and adds: identity of the R25 code/binary/toolchain, the option
sets of every configuration (from baselines/*.overrides and the run manifests), EOS, geometry, boundary conditions,
discrete equilibrium and perturbation, reference results with their evidence run, and the audit of the limit-cycle
criteria used in R19-R25. usage: p0_baseline.py OUT.json"""
import glob, hashlib, json, os, re, subprocess, sys
H = os.path.expanduser('~'); W = H + '/Documentos/PRIMS-F-ss1-mesh-20261123'; RES = H + '/Documentos/PRIMS-F-ss1-mesh-results-20261123'
D = W + '/validation/diagnostics/ss1_mesh_20261123'; B = D + '/baselines'


def sha(p):
    return hashlib.sha256(open(p, 'rb').read()).hexdigest()


def deck_body(p):
    out = {}
    for l in open(p, errors='replace'):
        l = l.split('!')[0]
        for part in l.split(','):
            if '=' in part:
                k, v = part.split('=', 1); out[k.strip().lower()] = v.strip()
    return out


def run(rnd, rid, keys=('nodes', 'n_riser', 'gas_eos', 'ps', 'tgas', 'jl', 'jg', 'closure_riser', 'time_dim', 'dt_max_s',
                         'time_scheme', 'spatial_reconstruction', 'muscl_limiter', 'bdf2_remap_history', 'perturbation_amplitude',
                         'initial_u_file', 'gas_flux_bound_speed', 'gas_residual_scale', 'separator_model', 'eps', 'rho_l0')):
    mp = f"{RES}/{rnd}/decks/{rid}.manifest.json"; dp = f"{RES}/{rnd}/decks/{rid}.nml"
    if not os.path.exists(mp):
        return dict(missing=True, round=rnd)
    m = json.load(open(mp)); body = deck_body(dp) if os.path.exists(dp) else {}
    return dict(round=rnd, run_uid=m.get('run_uid'), manifest_sha256=sha(mp), git_sha=m['git']['sha'],
                source_dirty=m['git'].get('source_dirty'), binary=os.path.basename(m['binary']['path']),
                binary_sha256=m['binary']['sha256'], deck_sha256=m['deck']['sha256'], deck_base=m['deck'].get('base'),
                params={k: body[k] for k in keys if k in body})


j24 = json.load(open(B + '/R24_SS1_BASELINE.json'))
tool = open('/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r26-20261128/backup/toolchain.txt').read()
mk = open(W + '/Makefile').read()
flags = re.findall(r'^(FFLAGS[A-Z_]*\s*[:?+]?=.*)$', mk, re.M)
git = lambda *a: subprocess.run(['git', '-C', W] + list(a), capture_output=True, text=True).stdout.strip()
ov = {os.path.basename(p)[:-10]: [l.strip() for l in open(p) if l.strip() and not l.startswith('#')]
      for p in sorted(glob.glob(B + '/*.overrides'))}
out = dict(
    name='R25_CATENARY_BASELINE', frozen_local='2026-11-28', purpose='frozen reference for PRIMS-F Catenary V1.0 qualification (R26)',
    case='SS1 = case 2 of Table 3, Balino, Burr & Nemoto (2010), IJMF 36 p.653 (Wordsworth et al. 1998 catenary rig): '
         'Ps 2.08 bar a, 19.7 C, jg0 0.11 m/s (std 1 atm/20 C), jl0 0.528 m/s; experiment T 85.6 s dP 0.51 bar; BBN model 80.4 s 0.22 bar x_max 2.92 m',
    identity=dict(head=git('rev-parse', 'HEAD'), commits={'cranfield_equipment': '52c2936', 'r25_docs_evidence': 'b2bbd69',
                  'main_untouched': git('rev-parse', 'f3717dd')}, tree_clean=git('status', '--porcelain') == '',
                  binary='prims_f_r25_final', binary_sha256=sha(RES + '/bin/prims_f_r25_final'),
                  binary_note='= prims_f_r25b (campaign binary of R25), rebuilt from 52c2936 with a clean tree: identical (final_r25/summary.txt)',
                  makefile_flags=flags, toolchain=tool.splitlines()),
    geometry=dict(source='deck + BBN 2010 p.654', pipeline_L_m=57.4, pipeline_beta_deg=-2.0, catenary_Z_m=9.886, catenary_X_m=6.435,
                  riser_length_s_t_m=12.5463, D_m=0.05254, eps_m=4.6e-5,
                  note='BBN 2010 uses D 0.0525018 m; the PRIMS-F deck keeps 0.05254 m (dissertation), documented since R22'),
    eos=dict(reference='ISOTHERMAL (Burr ideal gas, user decision R22)', historical='BAROTROPIC Cg = 343 m/s (dissertation), kept as default',
             liquid='linear, rho_l0 997.05 kg/m3'),
    boundary_conditions=dict(inlet='constant liquid and gas mass flow (mul = rho_l0 jl, mug = 1.2040309 jg; standard 1 atm/20 C)',
                             outlet='constant separator pressure Ps (Pa); CRANFIELD/lumped equipment = independent extensions (R24/R25), off'),
    initial_state=dict(equilibrium='discrete steady state computed by the solver (initial_u_file empty) or the frozen fixture U_ISO_N51_dp250 / U_BEN_N*_dp250',
                       perturbation='U3 *= 1 + perturbation_amplitude*exp(-((s - Lp)/(0.15 Lr))^2), amplitude 0.01 (main.f90:765-769): '
                                    'localized momentum bump at the junction, inventories unchanged, no periodic forcing'),
    option_sets=ov,
    configurations={
        'historical_dissertation': dict(groups=['1_historical_eos'], frozen='R18_SS1_BASELINE.overrides (+ R22_SS1_ROBUST)',
                                        regression='R5w_* reruns with prims_f_r25_final: bitwise (final_r25/summary.txt)'),
        'bbn_isothermal': dict(frozen='BURR_ISOTHERMAL_SS1_BASELINE / _ROBUST.overrides', reference_run=run('r23', 'BCREF_E_N51')),
        'euler_roe': dict(dt=0.0625, N51=77.187, N101=77.581, N201=77.865, unit='s (period, R24 conv table)', example=run('r23', 'BCREF_E_N51')),
        'euler_muscl': dict(dt=0.0625, N51=78.018, N101=78.075, N201=78.167),
        'bdf2_roe_restart': dict(dt=0.0625, N51=77.905, N101=78.258, N201=78.488, example=run('r23', 'T2_F_dt0.0625'),
                                 interrupted_fine_dt=run('r24', 'H2_F_N101_dt0.03125')),
        'bdf2_muscl_restart': dict(dt=0.0625, N101=78.729, N201=78.744, example=run('r24', 'S3_H_N201'),
                                   note='T_inf ~ 78.8 +- 0.1 s EXPLORATORY (R24 sec 5.5); N51 not run in R24'),
        'robust_options_r18_r25': dict(sets=[k for k in ov if 'ROBUST' in k or 'R2' in k],
                                       r25_final_regression='40/40 Fortran, pytest 123+22, options R13-R24 bitwise, R18 baseline bitwise'),
        'flux_gas': dict(groups=['6_flux_gas'], note="gas_residual_scale='FLUX' + gas_flux_bound_speed='GAS': exploratory, not default"),
        'cranfield_equipment': dict(note="separator_model='CRANFIELD' (52c2936), independent extension, off in every reference configuration",
                                    runs={k: run('r25', k) for k in ('E6_LCPC', 'E7c_METER10')}),
    },
    reference_results=j24.get('r24_report_metrics'),
    r24_groups=j24['groups'],
    limit_cycle_criteria_audit=[
        dict(rounds='R19', tool='r19_cycle_qualification.py', cycles='consecutive liquid-seal formations (front.csv event 1)',
             established='|dT|<=0.5 % T, |d dp|<=0.5 %, |dx_max|<=1 %, Poincare return at the seal <= 5e-3',
             qualified='>= 5 consecutive established cycles at the end of the run', fixed_before_analysis=True),
        dict(rounds='R21-R24', tool='r21_* / r23_cycles.py', cycles='P_b minima separated by > 40 s after t_skip (250 s)',
             metric='mean of the last 4 periods, dispersion = cycle-to-cycle std', established='not tested',
             limitation='fixed 40 s separation merges cycles with T < 40 s (OSC/SS3) and is not a convergence test'),
        dict(rounds='R25', tool='doe_an.sh / r25_doe.py', cycles='P_b minima in the window 600-1014 s', established='not tested',
             limitation='window-based mean, used for DOE contrasts only'),
        dict(rounds='R26', tool='r26_classify.py', cycles='P_b minima with prominence >= 0.3 window p-p and separation >= 0.4 T_fft',
             established='|dT|<=1 %, |dA|<=2 %, >= 5 consecutive at the end (map classification); R19 criteria kept for P3/P4.3 period qualification',
             frozen='evidence/r26/criteria/CRITERIA_R26.json'),
    ],
)
json.dump(out, open(sys.argv[1], 'w'), indent=1, default=str)
print('written', sys.argv[1], 'binary', out['identity']['binary_sha256'][:16], 'option sets', len(ov))
