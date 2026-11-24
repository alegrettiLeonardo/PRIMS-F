#!/usr/bin/env python3
"""Round 12 P0.3: why the first SEAL is delayed by one cycle with dt_max = 0.5 s.

Usage: dt_delay_analysis.py LINA.bin OUT_PREFIX LABEL=RUN_DIR [...]

Per run:
 * amplitude a1(t) = w1^H (U(t) - U_ss) / (w1^H v1) of the dominant unstable mode (left
   eigenvector w1 of the analytic linearization around the discrete steady state), from the
   field snapshots; growth rate and angular frequency fitted on ln|a1| and arg(a1) in the
   linear window;
 * backward-Euler prediction with the ACCEPTED step history (steps.csv):
     G(dt) = 1/(1 - lambda dt),  sigma_eff = -ln|1 - lambda dt|/dt,  omega_eff = -arg(1 - lambda dt)/dt,
   and the accumulated factor prod_k |G(dt_k)| / exp(sigma t) up to the first trough;
 * first trough of the junction gas flux G_g*(t) (junction_transmission.csv): time, value,
   configuration; first SEAL (G_g* = 0, configuration 7).
The first SEAL is a THRESHOLD event (G_g* reaching zero at a trough): a run whose trough stays
above zero seals one period later.
"""
import csv, json, os, sys
import numpy as np
import scipy.linalg as sla
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spectral_audit import read_analytic

OM_RHO, OM_U = 997.05, 0.53


def snapshots(run, ncell):
    t, U = [], []
    cur, buf = None, []
    with open(run + '/fields.csv') as f:
        r = csv.reader(f); next(r)
        for row in r:
            tt = float(row[0])
            if cur is None: cur = tt
            if tt != cur:
                if len(buf) == ncell: t.append(cur); U.append(buf)
                cur, buf = tt, []
            a, rl, rg, ul, ug = float(row[3]), float(row[8]), float(row[9]), float(row[6]), float(row[7])
            u1, u2 = (1 - a) * rl / OM_RHO, a * rg / OM_RHO
            buf.append((u1, u2, (u1 * ul + u2 * ug) / OM_U))
    if len(buf) == ncell: t.append(cur); U.append(buf)
    return np.array(t), np.array(U)


def main():
    lin, pref = sys.argv[1], sys.argv[2]
    d = read_analytic(lin)
    w, VL, VR = sla.eig(d['J'], left=True, right=True)
    lam = w / d['om_t']
    k = max((i for i in range(len(lam)) if lam[i].imag > 0), key=lambda i: lam[i].real)
    l1 = lam[k]; v1 = VR[:, k]; w1 = VL[:, k]
    Uss = np.asarray(d['U']).reshape(-1, 3)
    ncell = Uss.shape[0]
    res = dict(lambda_1_per_s=[l1.real, l1.imag], period_s=2 * np.pi / l1.imag, runs={})
    import matplotlib; matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    fig, ax = plt.subplots(3, 1, figsize=(9, 10), sharex=True)
    for arg in sys.argv[3:]:
        lab, run = arg.split('=', 1)
        t, U = snapshots(run, ncell)
        a1 = np.array([np.vdot(w1, (u - Uss).ravel()) / np.vdot(w1, v1) for u in U])
        st = list(csv.DictReader(open(run + '/steps.csv')))
        ts = np.array([float(r['time_s']) for r in st]); dts = np.array([float(r['dt_s']) for r in st])
        jt = list(csv.DictReader(open(run + '/junction_transmission.csv')))
        tj = np.array([float(r['time_s']) for r in jt]); gg = np.array([float(r['Gg_star_kg_m2_s']) for r in jt])
        cf = np.array([float(r['configuration']) for r in jt])
        seal = next((tj[i] for i in range(1, len(tj)) if cf[i] == 7.0 and cf[i - 1] == 4.0), None)
        m = (tj > 15) & (tj < 45)
        itr = np.argmin(gg[m]); t_tr, g_tr = tj[m][itr], gg[m][itr]
        # linear window: after the start-up transient, before the trough region
        win = (t >= 4.0) & (t <= 20.0)
        sig_fit = np.polyfit(t[win], np.log(np.abs(a1[win])), 1)[0]
        om_fit = np.polyfit(t[win], np.unwrap(np.angle(a1[win])), 1)[0]
        dtmax = dts.max()
        sig_eff = -np.log(abs(1 - l1 * dtmax)) / dtmax; om_eff = -np.angle(1 - l1 * dtmax) / dtmax
        # accumulated backward-Euler factor with the accepted steps up to t = 28 s, relative to exact growth
        sel = ts <= 28.0
        fac = np.prod(1 / np.abs(1 - l1 * dts[sel])) / np.exp(l1.real * dts[sel].sum())
        a28 = np.interp(28.0, t, np.abs(a1))
        res['runs'][lab] = dict(dt_max_s=float(dtmax), steps_to_28s=int(sel.sum()), sigma_fit=float(sig_fit), omega_fit=float(om_fit),
                                sigma_eff_theory=float(sig_eff), omega_eff_theory=float(om_eff),
                                BE_factor_to_28s=float(fac), abs_a1_at_28s=float(a28), abs_a1_at_4s=float(np.interp(4.0, t, np.abs(a1))),
                                first_trough_t_s=float(t_tr), first_trough_Gg=float(g_tr), Gg_start=float(gg[0]),
                                first_seal_s=None if seal is None else float(seal))
        ax[0].semilogy(t, np.abs(a1), label='%s (dt_max %.4g s)' % (lab, dtmax))
        ax[1].plot(tj, gg, label=lab); ax[2].step(tj, cf, where='post', label=lab)
    ref = min(res['runs'].values(), key=lambda r: r['dt_max_s'])
    for r in res['runs'].values():
        r['amp_ratio_28s_vs_finest_measured'] = r['abs_a1_at_28s'] / ref['abs_a1_at_28s']
        r['amp_ratio_28s_vs_finest_BE'] = r['BE_factor_to_28s'] / ref['BE_factor_to_28s']
    ax[0].set_ylabel('|a1(t)| dominant unstable mode'); ax[0].legend(fontsize=8); ax[0].grid(alpha=0.3)
    ax[0].set_title('SS1 N101: first SEAL vs dt_max (lambda1 = %.4f + %.4fi 1/s, T = %.1f s)' % (l1.real, l1.imag, 2 * np.pi / l1.imag))
    ax[1].set_ylabel('G_g* at the junction (kg m-2 s-1)'); ax[1].axhline(0, color='k', lw=0.6); ax[1].set_ylim(-0.02, 0.25); ax[1].grid(alpha=0.3)
    ax[2].set_ylabel('junction configuration (4 = H4, 7 = H7)'); ax[2].set_xlabel('t (s)'); ax[2].set_xlim(0, 66); ax[2].grid(alpha=0.3)
    fig.tight_layout(); fig.savefig(pref + '.png', dpi=130)
    json.dump(res, open(pref + '.json', 'w'), indent=1)
    print('lambda1 = %.5f %+.5fi 1/s' % (l1.real, l1.imag))
    for lab, r in res['runs'].items():
        print('%-10s dt %.4g: sigma fit %.5f (BE %.5f) omega fit %.5f (BE %.5f) | |a1|(28s) ratio vs finest: measured %.4f, BE %.4f | trough %.2f s Gg*=%.3e | SEAL %s' % (
            lab, r['dt_max_s'], r['sigma_fit'], r['sigma_eff_theory'], r['omega_fit'], r['omega_eff_theory'],
            r['amp_ratio_28s_vs_finest_measured'], r['amp_ratio_28s_vs_finest_BE'], r['first_trough_t_s'], r['first_trough_Gg'], r['first_seal_s']))


if __name__ == '__main__':
    main()
