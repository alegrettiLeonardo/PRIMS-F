"""Round 22 (P0.2, P0.4): independent audit of the gas equation of state of a run and of its stationary state.

The solver represents both gas equations of state by one coefficient K = dp/drho_g (rho_g = p/K):
  THESIS_BAROTROPIC  K = Cg^2,  Cg = 343 m/s          (linear barotropic gas of the dissertation)
  BURR_ISOTHERMAL    K = R T,   R = 287 J/(kg K)       (ideal gas at the constant temperature of the deck)
An isentropic ideal gas (p = const rho^gamma, c_s^2 = gamma R T) is NOT one of them and is not implemented;
gamma R T at 293.25 K is (343.3 m/s)^2, i.e. the barotropic coefficient of the dissertation equals the ISENTROPIC
sound speed used as if the gas law were linear.

Checks (no solver source is used; only its output files):
 1. pressure recovery: for every cell of the last stored field, the pressure that solves
        U1/rho_l(p) + U2/rho_g(p) = 1,  rho_l = rho_l0 + (p - p_l0)/c_l^2,  rho_g = p/K
    (closed form of the quadratic, evaluated with mpmath at 40 digits from the conservative state of
    checkpoint.dat) against the pressure, the densities and the void fraction written by the solver;
 2. the gas density written by the solver against p/K, and K against the contract file (gas_dp_drho_m2_s2);
 3. stationary state (when the run is a stationary run): pressure at the riser base, mean void fraction of the
    pipeline, void fraction and superficial velocities at the base and at the top of the riser, phase mass
    flows along the domain (uniformity = discrete steady state), against the values printed by Balino, Burr &
    Nemoto (2010), section 7, case 2.

usage: r22_eos_audit.py RUN_DIR OUT.json [D=0.05254 Lp=57.4 Cl=1498 rho_l0=997.05 P_l0=101325]
"""
import json
import math
import os
import sys

import mpmath as mp
import numpy as np

mp.mp.dps = 40
BBN = {'p_base_bar': 3.02, 'alpha_pipe': 0.558, 'alpha_base': 0.0381, 'jg_base_m_s': 0.0373, 'jl_base_m_s': 0.526,
       'alpha_top': 0.0526, 'jg_top_m_s': 0.0541, 'jl_top_m_s': 0.526}


def main():
    rdir, out_path = sys.argv[1:3]
    P = dict(D=0.05254, Lp=57.4, Cl=1498.0, rho_l0=997.05, P_l0=101325.0)
    for a in sys.argv[3:]:
        k, v = a.split('='); P[k] = float(v)
    contract = dict(l.strip().split('=', 1) for l in open(os.path.join(rdir, 'inlet_contract.txt')) if '=' in l)
    K = float(contract['gas_dp_drho_m2_s2'])
    lines = open(os.path.join(rdir, 'checkpoint.dat')).read().split('\n')
    head = lines[1].split()
    ncell, nd, npipe = int(head[0]), int(head[1]), int(head[2])
    rows = np.array([[float(v) for v in l.split()[:7]] for l in lines[2:2 + ncell]])
    U = rows[nd:ncell - nd, 4:7]
    omega_rho, omega_P = P['rho_l0'], P['P_l0']
    f = np.genfromtxt(os.path.join(rdir, 'fields.csv'), delimiter=',', names=True)
    n = ncell - 2 * nd
    q = f[f['time_s'] == f['time_s'].max()][-n:]
    a = mp.mpf(P['rho_l0']) - mp.mpf(P['P_l0']) / mp.mpf(P['Cl']) ** 2
    err = dict(p=0.0, rhog=0.0, rhol=0.0, alpha=0.0, rhog_vs_pK=0.0)
    for i in range(n):
        u1 = mp.mpf(float(U[i, 0])) * omega_rho; u2 = mp.mpf(float(U[i, 1])) * omega_rho
        # U1/(a + p/cl2) + U2 K/p = 1  ->  p^2/cl2 + p (a - U1 - U2 K/cl2) - a K U2 = 0
        cl2 = mp.mpf(P['Cl']) ** 2
        b = a - u1 - u2 * K / cl2
        p = (-b + mp.sqrt(b * b + 4 * a * K * u2 / cl2)) * cl2 / 2
        rg = p / K; rl = a + p / cl2; al = u2 / rg
        err['p'] = max(err['p'], float(abs(p - q['p_Pa'][i]) / p))
        err['rhog'] = max(err['rhog'], float(abs(rg - q['rhog_kg_m3'][i]) / rg))
        err['rhol'] = max(err['rhol'], float(abs(rl - q['rhol_kg_m3'][i]) / rl))
        err['alpha'] = max(err['alpha'], float(abs(al - q['alpha'][i])))
        err['rhog_vs_pK'] = max(err['rhog_vs_pK'], abs(q['rhog_kg_m3'][i] - q['p_Pa'][i] / K) / (q['p_Pa'][i] / K))
    out = {'run': os.path.basename(rdir.rstrip('/')), 'K_gas_m2_s2': K, 'c_gas_m_s': math.sqrt(K), 'cells': n,
           'max_relative_error_vs_independent_40_digit_recovery': err,
           'note': 'checkpoint.dat and fields.csv are written with 17 and ~16 significant digits; the comparison is limited by the checkpoint/field time being the same accepted state'}
    # stationary profile
    s = q['s_m']; al = q['alpha']; ul = q['ul_m_s']; ug = q['ug_m_s']; rl = q['rhol_kg_m3']; rg = q['rhog_kg_m3']; p = q['p_Pa']
    A = math.pi * P['D'] ** 2 / 4
    ip = s < P['Lp']
    gl = (1 - al) * rl * ul * A; gg = al * rg * ug * A
    ir = np.nonzero(~ip)[0]
    st = {'p_inlet_cell_bar': float(p[0] / 1e5), 'p_pipe_end_cell_bar': float(p[ip][-1] / 1e5), 'p_riser_base_cell_bar': float(p[ir[0]] / 1e5),
          'p_riser_top_cell_bar': float(p[ir[-1]] / 1e5), 'alpha_pipe_mean': float(al[ip].mean()), 'alpha_pipe_min_max': [float(al[ip].min()), float(al[ip].max())],
          'alpha_base': float(al[ir[0]]), 'alpha_top': float(al[ir[-1]]),
          'jg_base_m_s': float(al[ir[0]] * ug[ir[0]]), 'jl_base_m_s': float((1 - al[ir[0]]) * ul[ir[0]]),
          'jg_top_m_s': float(al[ir[-1]] * ug[ir[-1]]), 'jl_top_m_s': float((1 - al[ir[-1]]) * ul[ir[-1]]),
          'mdot_l_kg_s_min_max': [float(gl.min()), float(gl.max())], 'mdot_g_kg_s_min_max': [float(gg.min()), float(gg.max())],
          'mdot_l_relative_spread': float((gl.max() - gl.min()) / abs(gl.mean())), 'mdot_g_relative_spread': float((gg.max() - gg.min()) / abs(gg.mean())),
          'Mg_pipe_kg': float(np.sum(al[ip] * rg[ip]) * (s[1] - s[0]) * A), 'Vg_pipe_m3': float(np.sum(al[ip]) * (s[1] - s[0]) * A),
          'rho_g_pipe_end_kg_m3': float(rg[ip][-1]), 'ug_pipe_end_m_s': float(ug[ip][-1]), 'ul_pipe_end_m_s': float(ul[ip][-1])}
    # steadiness: largest relative change of the stored fields between the last two field times, and the
    # cell-centre mass flows away from the junction and the boundaries (the face fluxes, not the cell-centre
    # products, are the uniform quantities of the discrete steady state; the junction-adjacent cells differ)
    tf = np.unique(f['time_s'])
    if len(tf) >= 2:
        q0 = f[f['time_s'] == tf[-2]][-n:]
        st['max_relative_change_between_last_two_fields'] = {k: float(np.max(np.abs(q[k] - q0[k]) / np.maximum(np.abs(q[k]), 1e-300))) for k in ('p_Pa', 'alpha', 'ul_m_s', 'ug_m_s')}
        st['last_two_field_times_s'] = [float(tf[-2]), float(tf[-1])]
    npc = int(ip.sum())
    inner = np.r_[2:npc - 3, npc + 3:n - 2]
    st['mdot_l_relative_spread_interior'] = float((gl[inner].max() - gl[inner].min()) / abs(gl[inner].mean()))
    st['mdot_g_relative_spread_interior'] = float((gg[inner].max() - gg[inner].min()) / abs(gg[inner].mean()))
    st['mdot_l_mean_interior_kg_s'] = float(gl[inner].mean()); st['mdot_g_mean_interior_kg_s'] = float(gg[inner].mean())
    out['profile_last_field'] = st
    out['BBN2010_stationary_case2'] = BBN
    out['difference_to_BBN'] = {'p_base_bar': st['p_riser_base_cell_bar'] - BBN['p_base_bar'], 'alpha_pipe': st['alpha_pipe_mean'] - BBN['alpha_pipe'],
                                'alpha_base': st['alpha_base'] - BBN['alpha_base'], 'alpha_top': st['alpha_top'] - BBN['alpha_top'],
                                'jg_base_m_s': st['jg_base_m_s'] - BBN['jg_base_m_s'], 'jg_top_m_s': st['jg_top_m_s'] - BBN['jg_top_m_s'],
                                'jl_base_m_s': st['jl_base_m_s'] - BBN['jl_base_m_s']}
    json.dump(out, open(out_path, 'w'), indent=1)
    print(out['run'], 'K=%.2f c=%.3f' % (K, math.sqrt(K)), 'EOS errors', ' '.join('%s=%.2e' % kv for kv in err.items()))
    print('  p_base %.4f bar (BBN 3.02)  alpha_pipe %.4f (0.558)  alpha_base %.4f (0.0381)  alpha_top %.4f (0.0526)  jg_base %.4f (0.0373)  jg_top %.4f (0.0541)  jl_base %.4f (0.526)' % (
        st['p_riser_base_cell_bar'], st['alpha_pipe_mean'], st['alpha_base'], st['alpha_top'], st['jg_base_m_s'], st['jg_top_m_s'], st['jl_base_m_s']))
    print('  cell-centre mass flows, interior cells: liquid %.6f kg/s (spread %.2e)  gas %.6e kg/s (spread %.2e)   Mg_pipe %.5f kg  Vg_pipe %.5f m3' % (
        st['mdot_l_mean_interior_kg_s'], st['mdot_l_relative_spread_interior'], st['mdot_g_mean_interior_kg_s'], st['mdot_g_relative_spread_interior'], st['Mg_pipe_kg'], st['Vg_pipe_m3']))
    if 'max_relative_change_between_last_two_fields' in st:
        print('  change between the last two fields (%g, %g s):' % tuple(st['last_two_field_times_s']), ' '.join('%s=%.1e' % kv for kv in st['max_relative_change_between_last_two_fields'].items()))


main()
