#!/usr/bin/env python3
"""Round 27.3 report figures (static PNG). usage: r273_plots.py RESULTS_ROOT AUDIT_DIR

RESULTS_ROOT = .../PRIMS-F-ss1-mesh-results-20261123 ; AUDIT_DIR = audits/r27_3_.../ (figures go to AUDIT_DIR/plots).
One measure per axis (no dual axes); three validated categorical colours with line styles as secondary encoding;
a single-hue ramp for the space-time diagrams. A figure whose input run is missing is skipped and reported.
"""
import csv
import os
import sys

import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

RES, AUD = sys.argv[1], sys.argv[2]
OUT = os.path.join(AUD, 'plots')
os.makedirs(OUT, exist_ok=True)
C = ['#0072B2', '#D55E00', '#009E73']
LS = ['-', '--', ':']
plt.rcParams.update({'font.size': 9, 'axes.spines.top': False, 'axes.spines.right': False, 'axes.grid': True,
                     'grid.color': '#e6e6e6', 'grid.linewidth': 0.6, 'lines.linewidth': 1.4, 'figure.dpi': 130,
                     'axes.edgecolor': '#666666', 'legend.frameon': False})
done, skipped = [], []


def num(x):
    """Fortran list output drops the E of a three-digit exponent (9.87-115): restore it."""
    x = x.strip()
    if x in ('', 'NaN'):
        return np.nan
    try:
        return float(x)
    except ValueError:
        k = max(x.rfind('-'), x.rfind('+'))
        return float(x[:k] + 'E' + x[k:])


def table(path):
    r = list(csv.DictReader(open(path)))
    return {k.strip(): np.array([num(x[k]) for x in r]) for k in r[0].keys()}


def fields(run):
    a = np.genfromtxt(os.path.join(run, 'fields.csv'), delimiter=',', skip_header=1, usecols=(0, 1, 2, 3, 4, 5))
    dec = np.where(np.diff(a[:, 1]) < 0)[0]
    n = int(dec[0] + 1)
    nt = len(a) // n
    a = a[:n * nt].reshape(nt, n, 6)
    return a[:, 0, 0], a[0, :, 1], a[0, :, 2], a[:, :, 3], a[:, :, 4], a[:, :, 5]


def fig(name, fn):
    try:
        fn()
        plt.tight_layout()
        plt.savefig(os.path.join(OUT, name), bbox_inches='tight')
        plt.close('all')
        done.append(name)
    except Exception as e:  # missing run or column: reported, never silently replaced
        plt.close('all')
        skipped.append('%s (%s: %s)' % (name, type(e).__name__, str(e)[:80]))


def r273(run):
    return os.path.join(RES, 'r273', 'runs', run)


def f_holdup():
    t, s, th, al, h, p = fields(r273('X_T3C12_GFR'))
    fig_, ax = plt.subplots(figsize=(6.4, 3.4))
    ris = np.where(th > 0)[0]
    pick = [j for j in ris if (h[:, j] < 1e-10).any() and (h[np.argmax(h[:, j] < 1e-10):, j] > 1e-3).any()][:3]
    for k, j in enumerate(pick):
        y = np.where(h[:, j] > 0, h[:, j], np.nan)
        ax.semilogy(t, y, color=C[k], ls=LS[k], label='cell %d (s = %.2f m)' % (j + 1, s[j]))
        z = h[:, j] == 0
        if z.any():
            ax.plot(t[z], np.full(z.sum(), 1e-18), marker='v', ms=4, ls='', color=C[k])
    ax.set_ylim(5e-19, 3)
    ax.set_xlabel('time (s)')
    ax.set_ylabel('liquid holdup  e = U1/rho_l')
    ax.set_title('T3C12 window, gas-exposed top: riser cells empty to e = 0 (markers at the bottom) and refill', loc='left', fontsize=9)
    ax.legend(loc='lower left')


def f_pressure():
    a = table(os.path.join(RES, 'r272', 'runs', 'Z_T3C02_SG', 'monitor.csv'))
    b = table(os.path.join(r273('Z_T3C02_GFR'), 'monitor.csv'))
    fig_, ax = plt.subplots(figsize=(7.2, 3.2))
    ax.plot(a['time_s'], a['p_riser_base_Pa'] / 1e5, color=C[0], ls=LS[0], label='R27.2 golden (Z_T3C02_SG)')
    ax.plot(b['time_s'], b['p_riser_base_Pa'] / 1e5, color=C[1], ls=LS[1], label='R27.3 full configuration (Z_T3C02_GFR)')
    ax.set_xlabel('time (s)')
    ax.set_ylabel('pressure at the riser base (bar a)')
    ax.set_title('SS1 reference (BBN 2010, Table 3 case 2) from t = 0', loc='left', fontsize=9)
    ax.legend(loc='lower right')


def f_spacetime():
    t, s, th, al, h, p = fields(r273('X_T3C06_GFR'))
    ris = th > 0
    fig_, ax = plt.subplots(figsize=(6.4, 3.6))
    m = ax.pcolormesh(t, s[ris] - s[ris][0], al[:, ris].T, cmap='Blues', vmin=0, vmax=1, shading='nearest')
    cb = plt.colorbar(m, ax=ax)
    cb.set_label('void fraction')
    ax.set_xlabel('time (s)')
    ax.set_ylabel('distance along the riser (m)')
    ax.grid(False)
    ax.set_title('T3C06 window (reverse transmission active): void fraction in the riser', loc='left', fontsize=9)


def f_dt():
    a = table(os.path.join(r273('X_T4C01_GFR'), 'steps.csv'))
    fig_, ax = plt.subplots(2, 1, figsize=(6.4, 4.4), sharex=True)
    ax[0].semilogy(a['time_s'], a['dt_s'], color=C[0])
    ax[0].set_ylabel('accepted dt (s)')
    ax[0].set_title('T4C01 window with junction reversal: time step and Newton iterations', loc='left', fontsize=9)
    ax[1].plot(a['time_s'], a['newton_iterations'], color=C[1], lw=0.9)
    ax[1].set_ylabel('Newton iterations per step')
    ax[1].set_xlabel('time (s)')


def f_residual():
    a = table(os.path.join(r273('X_T4C06_GFR'), 'steps.csv'))
    fig_, ax = plt.subplots(figsize=(6.4, 3.0))
    ax.semilogy(a['time_s'], a['residual_norm'], color=C[0], lw=0.8)
    ax.axhline(1e-10, color='#666666', lw=0.8, ls='--')
    ax.text(a['time_s'][0], 1.3e-10, 'tolerance 1e-10 (unchanged)', fontsize=8, color='#444444')
    ax.set_xlabel('time (s)')
    ax.set_ylabel('converged residual norm')
    ax.set_title('T4C06 window, gas-exposed top: converged residual of every accepted step', loc='left', fontsize=9)


def f_front():
    a = table(os.path.join(r273('Z_T3C02_GFR'), 'front.csv'))
    fig_, ax = plt.subplots(figsize=(7.2, 3.0))
    ax.plot(a['time_s'], a['front_position_m'], color=C[0], lw=1.0)
    ax.set_xlabel('time (s)')
    ax.set_ylabel('liquid penetration into the pipeline (m)')
    ax.set_title('T3C02 from t = 0: seal formation, penetration and recession (12 seals, 11 unseals)', loc='left', fontsize=9)


def f_mass():
    a = table(os.path.join(r273('X_T3C12_GFR'), 'conservation.csv'))
    fig_, ax = plt.subplots(2, 1, figsize=(6.4, 4.4), sharex=True)
    ax[0].plot(a['time_s'], a['Ml_riser_kg'], color=C[0])
    ax[0].set_ylabel('liquid mass in the riser (kg)')
    ax[0].set_title('T3C12 window: riser liquid inventory and outlet liquid flow (never negative)', loc='left', fontsize=9)
    ax[1].plot(a['time_s'], a['mdot_l_out_kg_s'], color=C[1])
    ax[1].axhline(0, color='#666666', lw=0.8)
    ax[1].set_ylabel('liquid mass flow at the top (kg/s)')
    ax[1].set_xlabel('time (s)')


def f_hyp():
    r = list(csv.DictReader(open(os.path.join(AUD, 'evidence', 'hyperbolicity', 'hyp_map_r273.csv'))))
    fig_, ax = plt.subplots(figsize=(6.0, 3.2))
    for k, c in enumerate(sorted({x['configuration'] for x in r})):
        x = [float(v['p_bar_a']) for v in r if v['configuration'] == c]
        y = [float(v['min_separation_m_s']) for v in r if v['configuration'] == c]
        ax.plot(x, y, color=C[k], ls=LS[k], marker='o', ms=3, label=c)
    ax.set_ylim(0, None)
    ax.set_xlabel('pressure (bar a)')
    ax.set_ylabel('minimum eigenvalue separation (m/s)')
    ax.set_title('Sampled hyperbolicity map: 3.24 million states, none with a complex spectrum', loc='left', fontsize=9)
    ax.legend(loc='upper left')


def f_quad():
    d = os.path.join(AUD, 'evidence', 'quad_jacobian')
    fig_, ax = plt.subplots(figsize=(7.0, 3.4))
    for k, (f, lab) in enumerate([('jacd_h1e-5.csv', 'double, h = 1e-5'), ('jacq_h1e-12.csv', 'quadruple, h = 1e-12')]):
        r = list(csv.DictReader(open(os.path.join(d, f))))
        cell = np.array([float(x['cell']) for x in r])
        rel = np.array([float(x['max_relative_difference']) for x in r])
        ax.semilogy(cell, np.maximum(rel, 1e-24), ls='', marker='o' if k == 0 else 's', ms=2.5, color=C[k], label=lab)
    ax.axvline(64, color='#666666', lw=0.8, ls='--')
    ax.text(64.6, 1e-2, 'cell 64 (riser head front)', fontsize=8, color='#444444')
    ax.set_xlabel('cell')
    ax.set_ylabel('max relative difference, assembled vs differences')
    ax.set_title('Jacobian audit of step 831 -> 832 (r20/GBC_N51): pipeline cells 1-51, riser 52-102', loc='left', fontsize=9)
    ax.legend(loc='upper left', ncol=2)


def f_conv():
    runs = [('Z_T3C02_GFR', 'N51, dt_max 0.0625 s'), ('Z_T3C02_GFR_dt2', 'N51, dt_max 0.03125 s'), ('Z_T3C02_GFR_N101', 'N101, dt_max 0.0625 s')]
    fig_, ax = plt.subplots(figsize=(7.2, 3.2))
    n = 0
    for k, (r, lab) in enumerate(runs):
        p = os.path.join(r273(r), 'monitor.csv')
        if not os.path.exists(p):
            continue
        a = table(p)
        m = a['time_s'] >= 400
        ax.plot(a['time_s'][m], a['p_riser_base_Pa'][m] / 1e5, color=C[k], ls=LS[k], label=lab)
        n += 1
    if n < 2:
        raise RuntimeError('refinement runs not available')
    ax.set_xlabel('time (s)')
    ax.set_ylabel('pressure at the riser base (bar a)')
    ax.set_title('T3C02 from t = 0: time-step refinement (mesh refinement N101 not run)', loc='left', fontsize=9)
    ax.legend(loc='lower right')


for name, fn in [('holdup_log_T3C12.png', f_holdup), ('pressure_T3C02_golden_vs_r273.png', f_pressure),
                 ('spacetime_void_T3C06.png', f_spacetime), ('dt_newton_T4C01.png', f_dt), ('residual_T4C06.png', f_residual),
                 ('seal_front_T3C02.png', f_front), ('riser_liquid_mass_T3C12.png', f_mass), ('hyperbolicity_separation.png', f_hyp),
                 ('jacobian_audit_quad_vs_double.png', f_quad), ('convergence_T3C02.png', f_conv)]:
    fig(name, fn)
print('written:', ' '.join(done))
for s_ in skipped:
    print('SKIPPED:', s_)
