"""Round 23 (P3.2/P3.3): boundary tables from the digitized experimental series of Balino, Burr & Nemoto (2010), Fig. 10.

 - inlet gas MASS flow: Q_g0 (standard L/s) x rho_std of the deck (P_std = 101300 Pa, T_std = 293.15 K, R = 287:
   1.2040 kg/m3), rescaled by one constant factor so that its time mean equals the mass flow of the deck
   (mug x A = 2.8714e-4 kg/s): the DOE then isolates the FLUCTUATION, not a change of the mean (+3.3 % before scaling);
 - separator pressure: P_s (bar abs) shifted by one constant so that its time mean equals Ps of the deck (2.08 bar);
 - time: t_sim = t_exp - t_exp_min + t_sim_min, i.e. the first experimental minimum of P_b (1228 s) is placed on a
   chosen minimum of the simulated limit cycle (single, declared phase choice). The tables cover exactly
   t_exp = 1200 ... 1500 s; the solver refuses any step outside them (no extrapolation).
 - no filtering, no interpolation beyond the digitized columns (one point every ~0.64 s).

usage: r23_bc_tables.py FIG10_DIR T_SIM_MIN OUT_DIR
"""
import json, os, sys
import numpy as np

RHO_STD = 101300.0 / (287.0 * 293.15)
MDOT_DECK = 0.1324434043053912 * np.pi * 0.05254 ** 2 / 4
PS_DECK = 208000.0


def main():
    d, tsim_min, out = sys.argv[1], float(sys.argv[2]), sys.argv[3]
    os.makedirs(out, exist_ok=True)
    s = json.load(open(os.path.join(d, 'bbn2010_fig10.json')))
    texp_min = s['series']['P_b_bar']['cycle_minima_t_s'][0]
    q = np.loadtxt(os.path.join(d, 'bbn2010_fig10_Q_g0_L_s.csv'), delimiter=',', skiprows=1)
    p = np.loadtxt(os.path.join(d, 'bbn2010_fig10_P_s_bar.csv'), delimiter=',', skiprows=1)
    def tmean(t, v):
        return float(np.trapz(v, t) / (t[-1] - t[0]))
    mg = q[:, 1] * 1e-3 * RHO_STD
    fac = MDOT_DECK / tmean(q[:, 0], mg); mg = mg * fac
    ps = p[:, 1] * 1e5; shift = PS_DECK - tmean(p[:, 0], ps); ps = ps + shift
    tg = q[:, 0] - texp_min + tsim_min; tp = p[:, 0] - texp_min + tsim_min
    np.savetxt(os.path.join(out, 'inlet_gas_table.txt'), np.c_[tg, mg], fmt='%.6f %.9e',
               header='simulation time (s), inlet gas mass flow (kg/s); BBN2010 Fig.10a Q_g0 x %.4f x %.5f; t_exp - %.2f + %.3f' % (RHO_STD, fac, texp_min, tsim_min))
    np.savetxt(os.path.join(out, 'separator_pressure_table.txt'), np.c_[tp, ps], fmt='%.6f %.3f',
               header='simulation time (s), separator pressure (Pa abs); BBN2010 Fig.10b P_s + %.1f Pa; t_exp - %.2f + %.3f' % (shift, texp_min, tsim_min))
    meta = {'rho_std_kg_m3': RHO_STD, 'mdot_deck_kg_s': MDOT_DECK, 'gas_scale_factor': fac, 'gas_mean_before_scaling_kg_s': MDOT_DECK / fac,
            'ps_shift_Pa': shift, 'texp_first_minimum_s': texp_min, 'tsim_aligned_minimum_s': tsim_min,
            'table_window_sim_s': [float(min(tg[0], tp[0])), float(max(tg[-1], tp[-1]))],
            'gas_min_max_kg_s': [float(mg.min()), float(mg.max())], 'ps_min_max_Pa': [float(ps.min()), float(ps.max())],
            'gas_rel_peak_to_peak': float((mg.max() - mg.min()) / MDOT_DECK), 'ps_peak_to_peak_bar': float((ps.max() - ps.min()) / 1e5)}
    json.dump(meta, open(os.path.join(out, 'tables.json'), 'w'), indent=1)
    print(json.dumps(meta))


main()
