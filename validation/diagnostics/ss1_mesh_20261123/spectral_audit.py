#!/usr/bin/env python3
"""P0.1 (round 8): high-frequency spectral audit of the semi-discrete SS1 operator.

Usage: spectral_audit.py OUTDIR LINA_N51.bin LINA_N101.bin ... [--fd LIN_N51.bin ...]

Input: analytic linearizations written by PRIMS_LINEARIZATION_KIND=ANALYTIC (kind 2):
J_L = dL/dU (M = I), per-cell primitives v, flux Jacobian A and source Jacobian dS.
Optionally round-7 finite-difference files (kind 1) to validate the analytic J.

Per mesh (all rates in 1/s = lambda_nd / omega_t):
  * steadiness max|L|/scale;
  * hyperbolicity: eigenvalues of A per cell (real? minimum gap between speeds);
  * frozen-coefficient symbol P(k) = -i k A + dS per cell: high-frequency limit
    sigma_inf = max_i Re (R^-1 dS R)_ii (strictly hyperbolic cells), and the
    maximum over k of max Re eig P(k) (k on a log grid up to the mesh Nyquist);
  * spectrum of J_L: sigma_max(h), Re by frequency band, the rightmost modes;
  * spectrum of J_L - blockdiag(dS): role of the sources;
  * mode families tracked by SHAPE: eigenvectors (solver-scaled, phase-normalized)
    interpolated on a common grid of physical arc length; MAC between meshes.
A positive discrete eigenvalue is not a proof of continuum instability.
"""
import json
import os
import sys
import numpy as np

SC_FLOOR = np.array([1e-3, 1e-7, 1.0])


def read_analytic(p):
    with open(p, 'rb') as f:
        n, nd, npipe, kind = np.fromfile(f, np.int32, 4)
        assert kind == 2, 'not an analytic linearization'
        om_t, om_u, lr = np.fromfile(f, np.float64, 3)
        th, w = np.fromfile(f, np.float64, n), np.fromfile(f, np.float64, n)
        U = np.stack([np.fromfile(f, np.float64, n) for _ in range(3)], 1)
        L = np.stack([np.fromfile(f, np.float64, n) for _ in range(3)], 1)
        m = 3 * n
        J = np.fromfile(f, np.float64, m * m).reshape(m, m, order='F')
        v = np.fromfile(f, np.float64, 6 * n).reshape(6, n, order='F').T
        A = np.fromfile(f, np.float64, 9 * n).reshape(3, 3, n, order='F').transpose(2, 0, 1)
        dS = np.fromfile(f, np.float64, 9 * n).reshape(3, 3, n, order='F').transpose(2, 0, 1)
        st = np.fromfile(f, np.int32, n)
        assert not f.read()
    return dict(n=int(n), npipe=int(npipe), om_t=om_t, om_u=om_u, Lr=lr, theta=th, width=w, U=U, L=L,
                J=J, v=v, A=A, dS=dS, status=st)


def read_fd(p):
    with open(p, 'rb') as f:
        n, nd, npipe = np.fromfile(f, np.int32, 3)
        om_t, om_u, lr = np.fromfile(f, np.float64, 3)
        np.fromfile(f, np.float64, 2 * n + 6 * n)
        m = 3 * n
        jl = np.fromfile(f, np.float64, m * m).reshape(m, m, order='F')
        jf = np.fromfile(f, np.float64, m * m).reshape(m, m, order='F')
    return dict(n=int(n), om_t=om_t, JLAG=jl, JFULL=jf)


def scales(U):
    return np.maximum(np.abs(U), SC_FLOOR)


def hyperbolicity(d):
    real, gap, sig_inf, kmax_growth, speeds = [], [], [], [], []
    for i in range(d['n']):
        A, S = d['A'][i], d['dS'][i]
        lam, R = np.linalg.eig(A)
        real.append(float(np.max(np.abs(lam.imag))))
        lr = np.sort(lam.real)
        gap.append(float(np.min(np.diff(lr))))
        speeds.append(lr.tolist())
        if np.max(np.abs(lam.imag)) == 0 and np.min(np.diff(lr)) > 0:
            B = np.linalg.solve(R.real, S @ R.real)
            sig_inf.append(float(np.max(np.diag(B))))
        else:
            sig_inf.append(np.nan)
        # frozen symbol over k (nondimensional wavenumber, up to the cell Nyquist pi/width)
        ks = np.concatenate([[0.0], np.logspace(-2, np.log10(np.pi / d['width'][i]) + 1, 60)])
        kmax_growth.append(float(max(np.max(np.linalg.eigvals(-1j * k * A + S).real) for k in ks)))
    return dict(max_imag_speed=float(np.max(real)), min_speed_gap=float(np.min(gap)),
                cell_min_gap=int(np.argmin(gap)), sigma_inf_cells=sig_inf, symbol_max_growth_cells=kmax_growth,
                speeds=speeds)


def spectrum(J, om_t):
    w, V = np.linalg.eig(J)
    return w / om_t, V


def mode_shapes(d, w, V, s_m, grid, idx):
    """Solver-scaled eigenvector magnitude per variable, normalized, on a common grid."""
    sc = scales(d['U']).ravel()
    out = []
    for i in idx:
        x = (V[:, i] / sc).reshape(-1, 3)
        k = np.argmax(np.abs(x).ravel())
        x = x / x.ravel()[k]  # phase/scale normalization at the peak
        g = np.stack([np.interp(grid, s_m, x[:, c].real) + 1j * np.interp(grid, s_m, x[:, c].imag)
                      for c in range(3)], 1).ravel()
        out.append(g / np.linalg.norm(g))
    return out


def mac(a, b):
    return float(abs(np.vdot(a, b)) ** 2 / (np.vdot(a, a).real * np.vdot(b, b).real))


def main():
    outdir = sys.argv[1]
    os.makedirs(outdir, exist_ok=True)
    args = sys.argv[2:]
    fd = []
    if '--fd' in args:
        i = args.index('--fd'); fd = args[i + 1:]; args = args[:i]
    res = dict(meshes={}, fd_validation={}, tracking=[])
    data, spectra = [], []
    grid = None
    for p in args:
        d = read_analytic(p)
        lab = 'N%d' % d['npipe']
        s_m = np.cumsum(d['width'] * d['Lr']) - 0.5 * d['width'] * d['Lr']
        if grid is None:
            grid = np.linspace(s_m[0], s_m[-1], 400)
        w, V = spectrum(d['J'], d['om_t'])
        # L = S - [F]/ds  =>  J_L contains +blockdiag(dS); removing it isolates the flux operator
        wS = np.linalg.eigvals(d['J'] - blockdiag(d['dS'])) / d['om_t']
        hyp = hyperbolicity(d)
        sig_inf = np.array(hyp['sigma_inf_cells']) / d['om_t']
        sym = np.array(hyp['symbol_max_growth_cells']) / d['om_t']
        im = np.abs(w.imag)
        bands = {}
        edges = [0, 0.2, 0.5, 1, 2, 5, 10, 20, 50, 100, 1e9]
        for a, b in zip(edges[:-1], edges[1:]):
            sel = (im >= a) & (im < b)
            if sel.any():
                bands['[%g,%g) rad/s' % (a, b)] = dict(n=int(sel.sum()), max_re=float(w.real[sel].max()))
        top = np.argsort(-w.real)
        top = [i for i in top if w[i].imag >= -1e-12][:12]
        shapes = mode_shapes(d, w, V, s_m, grid, top)
        sc = scales(d['U'])
        r = dict(cells=d['n'], omega_t_s=d['om_t'], steadiness=float(np.max(np.abs(d['L']) / sc)),
                 point_state_failures=int((d['status'] != 0).sum()),
                 sigma_max=float(w.real.max()), n_unstable=int((w.real > 0).sum()),
                 max_abs_im=float(im.max()), bands=bands,
                 sigma_max_without_sources=float(wS.real.max()), n_unstable_without_sources=int((wS.real > 0).sum()),
                 hyperbolic_all_cells=bool(hyp['max_imag_speed'] == 0.0), min_speed_gap=hyp['min_speed_gap'],
                 sigma_inf_max=float(np.nanmax(sig_inf)), sigma_inf_cell=int(np.nanargmax(sig_inf)),
                 sigma_inf_pipe_max=float(np.nanmax(sig_inf[:d['npipe']])),
                 sigma_inf_riser_max=float(np.nanmax(sig_inf[d['npipe']:])),
                 symbol_growth_max=float(np.max(sym)),
                 rightmost=[dict(re=float(w[i].real), im=float(w[i].imag),
                                 period_s=(float(2 * np.pi / w[i].imag) if w[i].imag > 1e-12 else None))
                            for i in top])
        res['meshes'][lab] = r
        data.append((lab, d, s_m, w, top, shapes))
        print(f"== {lab}: cells={d['n']} steady={r['steadiness']:.1e} sigma_max={r['sigma_max']:+.4e} "
              f"n_unst={r['n_unstable']} max|Im|={r['max_abs_im']:.2e} | no-source sigma_max={r['sigma_max_without_sources']:+.3e} "
              f"(n_unst={r['n_unstable_without_sources']}) | hyperbolic={r['hyperbolic_all_cells']} gap={r['min_speed_gap']:.3e} "
              f"| sigma_inf max={r['sigma_inf_max']:+.4e} (pipe {r['sigma_inf_pipe_max']:+.3e}, riser {r['sigma_inf_riser_max']:+.3e}) "
              f"symbol max={r['symbol_growth_max']:+.4e}")
        for k, b in bands.items():
            print(f"     band {k:>18s}: n={b['n']:5d} max Re={b['max_re']:+.4e}")
    # shape tracking between consecutive meshes
    for (la, da, sa, wa, ta, ha), (lb, db, sb, wb, tb, hb) in zip(data, data[1:]):
        for ia, shape_a in zip(ta[:8], ha[:8]):
            macs = [mac(shape_a, s) for s in hb]
            j = int(np.argmax(macs))
            res['tracking'].append(dict(coarse=la, fine=lb, coarse_re=float(wa[ia].real), coarse_im=float(wa[ia].imag),
                                        fine_re=float(wb[tb[j]].real), fine_im=float(wb[tb[j]].imag), mac=macs[j]))
            print(f"  track {la}->{lb}: ({wa[ia].real:+.4f},{wa[ia].imag:.4f}) -> ({wb[tb[j]].real:+.4f},{wb[tb[j]].imag:.4f}) MAC={macs[j]:.3f}")
    for p in fd:
        f = read_fd(p)
        lab = 'N%d' % (f['n'] // 2)
        match = [x for x in data if x[1]['n'] == f['n']]
        if not match:
            continue
        d = match[0][1]
        wl = np.linalg.eigvals(f['JLAG']) / f['om_t']
        wa = np.linalg.eigvals(d['J']) / d['om_t']
        rel = float(np.linalg.norm(d['J'] - f['JLAG']) / np.linalg.norm(f['JLAG']))
        tl = sorted(wl, key=lambda z: -z.real)[:6]; ta_ = sorted(wa, key=lambda z: -z.real)[:6]
        res['fd_validation'][lab] = dict(rel_frobenius_analytic_vs_fdlag=rel,
                                         fd_lag_rightmost=[[float(z.real), float(z.imag)] for z in tl],
                                         analytic_rightmost=[[float(z.real), float(z.imag)] for z in ta_])
        print(f"  FD check {lab}: ||J_an - J_FDLAG||/||J_FDLAG|| = {rel:.2e}; rightmost FD {tl[0]:.5f} analytic {ta_[0]:.5f}")
    json.dump(res, open(os.path.join(outdir, 'spectral_audit.json'), 'w'), indent=1)
    plot(outdir, data)


def blockdiag(dS):
    n = dS.shape[0]
    M = np.zeros((3 * n, 3 * n))
    for i in range(n):
        M[3 * i:3 * i + 3, 3 * i:3 * i + 3] = dS[i]
    return M


def plot(outdir, data):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    fig, ax = plt.subplots(1, 2, figsize=(13, 5))
    for lab, d, s_m, w, top, shapes in data:
        sel = w.imag >= 0
        ax[0].scatter(w.imag[sel], w.real[sel], s=6, label=lab)
        ax[1].scatter(w.imag[sel], w.real[sel], s=10, label=lab)
    ax[0].set_xscale('symlog', linthresh=0.1); ax[0].set_xlabel('Im λ (rad/s)'); ax[0].set_ylabel('Re λ (1/s)')
    ax[0].set_title('Semi-discrete spectrum (all modes)'); ax[0].axhline(0, color='k', lw=0.6); ax[0].legend()
    ax[1].set_xlim(0, 2.5); ax[1].set_ylim(-0.5, 0.15); ax[1].axhline(0, color='k', lw=0.6)
    ax[1].set_xlabel('Im λ (rad/s)'); ax[1].set_ylabel('Re λ (1/s)'); ax[1].set_title('Low-frequency riser modes'); ax[1].legend()
    fig.tight_layout(); fig.savefig(os.path.join(outdir, 'spectrum_by_mesh.png'), dpi=130); plt.close(fig)
    fig, axs = plt.subplots(4, 1, figsize=(10, 11), sharex=True)
    grid = None
    for lab, d, s_m, w, top, shapes in data:
        if grid is None:
            grid = np.linspace(s_m[0], s_m[-1], 400)
        for m in range(4):
            g = np.abs(shapes[m].reshape(-1, 3))
            axs[m].plot(grid, np.linalg.norm(g, axis=1), label=f"{lab}: λ={w[top[m]].real:+.4f}{w[top[m]].imag:+.3f}i")
    for m in range(4):
        axs[m].axvline(57.4, color='k', ls='--', lw=0.7); axs[m].set_ylabel('|φ| (scaled)'); axs[m].legend(fontsize=7)
        axs[m].set_title(f'rightmost mode #{m + 1} (sorted by Re), shape on arc length; dashed = junction', fontsize=9)
    axs[-1].set_xlabel('s (m) along pipe + riser')
    fig.tight_layout(); fig.savefig(os.path.join(outdir, 'mode_shapes.png'), dpi=130); plt.close(fig)


if __name__ == '__main__':
    main()
