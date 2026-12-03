#!/usr/bin/env python3
"""R27.8 P3.5: pneumatic capacitance of the pipeline and Boe (1981) number at the initial (steady) state of each run.

Hypotheses actually used by the solver: isothermal ideal gas rho_g = p / C_g^2 (gas_eos='ISOTHERMAL', C_g from the run
metadata: the sound speed scale nCg times the velocity scale is not needed: C_g^2 = p / rho_g is recovered from the
monitor), slightly compressible liquid (neglected here, C_l = 1498 m/s).
  m_g,pipe = sum alpha_i rho_g(p_i) A dx  ->  C_frozen = dm_g/dp |_(alpha fixed) = V_g / C_g^2 = m_g,pipe / p_mean;
  the stratified level also moves with p (alpha grows when the pipe gas is compressed out of the riser): the frozen value
  is a lower bound of the effective capacitance.
Boe criterion for severe slugging (gas penetration slower than liquid accumulation in the riser):
  Pi_B = u_gs rho_l g alpha_p L_p / (p u_ls)   (Pi_B < 1: severe slugging predicted)
with u_gs, u_ls at pipe conditions from the inlet mass flows and alpha_p the mean pipe void fraction.
Usage: r278_capacitance.py OUT.csv LABEL=RUN_DIR [...]
"""
import csv
import math
import sys

LP, D, G, RHO_L = 57.4, 0.05254, 9.81, 997.05
A = math.pi * D * D / 4.0


def first_row(run):
    with open(run + '/monitor.csv') as f:
        r = csv.reader(f)
        h = [x.strip() for x in next(r)]
        row = next(r)
        return {k: float(v) for k, v in zip(h, row) if v.strip()}


def main():
    out = sys.argv[1]
    rows = []
    for spec in sys.argv[2:]:
        lab, run = spec.split('=', 1)
        m = first_row(run)
        p_in, p_end = m['p_in_Pa'], m['p_pipe_end_Pa']
        pm = 0.5 * (p_in + p_end)
        mg = m['Mg_pipe_kg']
        ml = m['Ml_pipe_kg']
        alpha_p = 1.0 - ml / (RHO_L * A * LP)
        rho_g = mg / (alpha_p * A * LP)
        cg2 = pm / rho_g
        cap = mg / pm
        mdl, mdg = m['mdot_l_in_kg_s'], m['mdot_g_in_kg_s']
        ugs = mdg / (rho_g * A)
        uls = mdl / (RHO_L * A)
        pib = ugs * RHO_L * G * alpha_p * LP / (pm * uls)
        # time to raise the pipe pressure by the hydrostatic head of a liquid-full riser segment of 1 m at the inlet
        # gas rate: tau_1m = C * rho_l g / mdot_g
        tau = cap * RHO_L * G / mdg
        rows.append([lab, f"{p_in/1e5:.4f}", f"{p_end/1e5:.4f}", f"{alpha_p:.4f}", f"{alpha_p*A*LP*1e3:.2f}",
                     f"{mg:.5f}", f"{math.sqrt(cg2):.1f}", f"{cap:.4e}", f"{mdg:.4e}", f"{mdl:.4f}", f"{ugs:.4f}",
                     f"{uls:.4f}", f"{pib:.4f}", 'SS_PREDICTED' if pib < 1 else 'NO_SS', f"{tau:.2f}"])
    with open(out, 'w', newline='') as f:
        w = csv.writer(f, lineterminator='\n')
        w.writerow(['case', 'p_in_bar', 'p_pipe_end_bar', 'alpha_pipe_mean', 'V_gas_pipe_L', 'm_gas_pipe_kg',
                    'C_g_m_s', 'C_frozen_kg_per_Pa', 'mdot_g_in_kg_s', 'mdot_l_in_kg_s', 'u_gs_pipe_m_s',
                    'u_ls_m_s', 'Boe_Pi', 'Boe_verdict', 'tau_1m_head_s'])
        w.writerows(rows)
    for r in rows:
        print(' | '.join(r))


if __name__ == '__main__':
    main()
