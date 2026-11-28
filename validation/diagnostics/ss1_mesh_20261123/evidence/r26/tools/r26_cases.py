#!/usr/bin/env python3
"""R26 P4.1 case matrix: Balino, Burr & Nemoto (2010), IJMF 36, 643-660, Tables 3 (p.653, Ps ~ 1 bar g) and 4
(p.653, Ps ~ 2 bar g); experiments of Wordsworth et al. (1998, CALtec CR 6820), catenary riser. Transcribed from the
local PDF (10.1016@j.ijmultiphaseflow.2010.04.003.pdf, PDF page 11). Columns: Ps (bar a), T (C), j_g0 (m/s, gas at
standard conditions 1 atm / 20 C), j_l0 (m/s), experimental type, dP_exp (bar, 'Max' = maximum amplitude), T_exp (s,
FFT of the riser-base pressure, 1500 s records at 10 Hz, p.652-653), and the BBN model results T_sim, dP_sim, x_max
(m). NA = not available / stable in the paper. Nothing here is a PRIMS-F result.

Deck recipe (R24 IND_T4C8, unchanged): base r23 BCREF_E_N51 (Burr isothermal EOS, Euler/Roe, N51, dt 0.0625,
Bendiksen riser, robust R18-R22 option set, momentum perturbation 1 % at the junction), overrides
Ps = Ps*1e5, Tgas = T + 273.15, jl, jg, mul = rho_l0 * jl (rho_l0 = 997.05), mug = 1.2040309482308296 * jg.
"""
import json, sys

RHO_L0 = 997.05
RHO_G_STD = 0.08428216637615807 / 0.07          # = 1.2040309482308296 (R24 recipe)
# case: (Ps, T, jg0, jl0, type, dP_exp, dP_max_flag, T_exp, T_sim, dP_sim, x_max)
T3 = {
    1: (2.03, 19.6, 1.14, 0.300, 'OSC', 0.65, True, 50.6, 38.1, 0.70, 0.0),
    2: (2.08, 19.7, 0.11, 0.528, 'SS1', 0.51, False, 85.6, 80.4, 0.22, 2.92),
    3: (2.04, 20.1, 0.07, 0.26, 'SS1', 0.74, False, 228, 397, 0.59, 8.75),
    4: (1.93, 21.4, 0.07, 0.13, 'SS1', 0.95, False, 271, 556, 0.79, 11.08),
    5: (1.69, 18.6, 0.13, 0.10, 'SS1', 0.99, False, 291, 335, 0.81, 8.09),
    6: (2.01, 19.7, 0.72, 0.29, 'SS3', 0.90, False, 62.9, 52.7, 0.71, 2.14),
    7: (2.01, 21.7, 0.65, 0.18, 'SS3', 0.80, True, 80.4, 67.4, 0.79, 0.76),
    8: (2.01, 22.0, 0.19, 0.16, 'SS3', 0.90, False, 151, 211, 0.79, 6.53),
    9: (1.96, 17.2, 0.41, 0.10, 'SS3', 0.87, True, 112, 119, 0.81, 0.08),
    10: (1.95, 18.7, 0.41, 0.11, 'SS3', 0.78, True, 113, 119, 0.81, 0.06),
    11: (2.01, 19.8, 0.48, 0.28, 'SS3', 0.86, False, 76, 72.2, 0.72, 4.16),
    12: (2.01, 20.0, 0.28, 0.28, 'SS3', 0.83, False, 94.6, 120, 0.70, 6.98),
    13: (2.06, 20.0, 1.16, 0.547, 'OSC', 0.69, True, None, 26.8, 0.63, 1.39),    # T_exp 19.3-33.8
    14: (2.08, 18.7, 1.86, 0.82, 'SF', None, False, None, None, 0.0, 0.0),        # simulated stable
    15: (2.07, 20.0, 0.73, 0.546, 'OSC', 0.66, True, None, 35.3, 0.57, 3.16),     # T_exp 25.3-41.9
    16: (1.94, 18.7, 0.114, 1.39, 'PF', None, False, None, None, 0.0, 0.0),       # simulated stable
    17: (2.06, 18.7, 0.46, 0.84, 'OSC', 0.60, False, 21.8, 23.7, 0.25, 0.80),
    18: (2.05, 19.9, 0.45, 0.540, 'OSC', 0.57, False, 32.0, 45.7, 0.48, 4.48),
    19: (2.07, 19.8, 0.27, 0.536, 'OSC', 0.62, False, 47.6, 59.2, 0.39, 4.43),
    20: (2.05, 18.5, 0.85, 0.83, 'OSC', 0.37, False, 28.7, 25.9, 0.15, 0.67),
    21: (2.07, 19.8, 0.09, 0.76, 'OSC', 0.32, True, None, 35.5, 0.08, 0.66),      # T_exp 32.9-65.8
}
T3_TEXP_RANGE = {13: (19.3, 33.8), 15: (25.3, 41.9), 21: (32.9, 65.8)}
T4 = {
    1: (2.62, 18.4, 0.46, 0.16, 'SS3', 0.83, False, 81.4, 92.3, 0.73, 1.84),
    2: (2.62, 17.8, 0.21, 0.11, 'SS3', 0.76, False, 119, 200, 0.74, 4.08),
    3: (2.69, 17.7, 0.50, 0.32, 'SS2', 0.92, True, 66.7, 58.2, 0.55, 3.07),
    4: (2.65, 18.0, 0.10, 0.13, 'SS2', 0.87, False, 170, 322, 0.59, 6.24),
    5: (2.62, 18.4, 0.26, 0.14, 'SS2', 0.83, False, 116, 145, 0.71, 3.96),
    6: (2.64, 19.0, 0.12, 0.10, 'SS2', 0.93, False, 225, 334, 0.71, 5.82),
    7: (2.69, 17.6, 0.30, 0.30, 'SS2', 0.83, False, 76.1, 80.7, 0.47, 3.93),
    8: (2.69, 17.8, 0.07, 0.29, 'SS1', 0.68, False, 109, 137, 0.19, 2.32),
    9: (2.64, 18.5, 0.06, 0.10, 'SS1', 0.94, False, 301, 560, 0.65, 7.06),
    10: (2.76, 16.4, 0.104, 0.57, 'SS1', 0.48, True, 63.0, 44.5, 0.09, 0.67),
    11: (2.73, 17.4, 0.10, 0.26, 'SS1', 0.71, False, 126, 143, 0.28, 3.32),
    12: (2.70, 17.8, 0.03, 0.29, 'SS1', 0.69, False, 136, 153, 0.09, 1.18),
    # cases 13-20 added during the R26 write-up (omitted from the first matrix; no R26 result of these cases existed
    # when they were added). SLUG/BF = slug / bubbly flow observed experimentally, not severe slugging (p.653);
    # the BBN model gives 'Stable' for 13, 14 and 20.
    13: (2.71, 16.5, 0.70, 0.84, 'SLUG', None, False, None, None, 0.0, 0.0),     # simulated stable
    14: (2.66, 16.6, 0.14, 1.38, 'SLUG', None, False, None, None, 0.0, 0.0),     # simulated stable
    15: (2.72, 16.3, 0.23, 0.81, 'OSC', 0.40, False, 29.0, 22.7, 0.09, 0.0),
    16: (2.67, 17.5, 0.67, 0.30, 'OSC', 0.82, False, 70.2, 50.3, 0.63, 1.99),
    17: (2.67, 17.7, 1.15, 0.316, 'OSC', 0.70, True, 28.8, 37.4, 0.67, 0.0),
    18: (2.73, 16.7, 0.47, 0.65, 'OSC', 0.58, True, 28.5, 28.7, 0.25, 0.88),
    19: (2.74, 16.6, 0.27, 0.61, 'OSC', 0.46, False, 38.6, 35.3, 0.18, 1.01),
    20: (2.73, 16.7, 0.127, 0.835, 'BF', None, False, None, None, 0.0, 0.0),     # simulated stable
}
UNC = {  # +- of the table (Ps, T, jg0, jl0) for the cases used in the uncertainty budget (p.653)
    ('T3', 2): (0.03, 0.1, 0.01, 0.008),
}


def overrides(Ps, T, jg, jl):
    return [f"Ps={Ps*1e5:.1f}", f"Tgas={T+273.15:.2f}", f"jl={jl}", f"jg={jg}",
            f"mul={RHO_L0*jl:.10g}", f"mug={RHO_G_STD*jg:.16g}"]


def matrix():
    out = []
    for tab, d in (('T3', T3), ('T4', T4)):
        for c, v in d.items():
            Ps, T, jg, jl, typ, dpe, dmax, te, ts, dps, xm = v
            out.append(dict(id=f"M26_{tab}C{c:02d}", table=tab, case=c, Ps_bar_a=Ps, T_C=T, jg0=jg, jl0=jl,
                            type_exp=typ, dP_exp_bar=dpe, dP_exp_is_max=dmax, T_exp_s=te,
                            T_exp_range_s=T3_TEXP_RANGE.get(c) if tab == 'T3' else None,
                            T_bbn_s=ts, dP_bbn_bar=dps, x_max_bbn_m=xm, overrides=overrides(Ps, T, jg, jl),
                            source=f"Balino, Burr & Nemoto (2010) Table {tab[1]} case {c}, p.653"))
    return out


if __name__ == '__main__':
    m = matrix()
    json.dump(m, open(sys.argv[1], 'w'), indent=1)
    for r in m:
        print(r['id'], r['type_exp'], ' '.join(r['overrides']))
