#!/usr/bin/env python3
"""R27.8 P3.3: eigen-residuals, eigenvalue condition numbers (left/right eigenvectors), spatial participation and the
component structure of the rightmost modes of J_FULL / J_LAG (PRIMS_LINEARIZATION_OUT stream file).

For each of the K rightmost eigenvalues (Im >= 0):
  residual  = ||J x - lambda x|| / (||J|| ||x||)           (dense LAPACK eigensolution check)
  kappa     = 1 / |y^H x|  with ||x|| = ||y|| = 1          (eigenvalue condition number; large -> non-normal)
  energy by section, by component (U1 liquid, U2 gas, U3 mixture flux) on the scaled unknowns, and the 5 cells of
  largest right-eigenvector magnitude (spatial localization, 1 = first pipe cell, N_pipe+1 = riser base).
  sens_i = |y_i||x_i| / sum_j |y_j||x_j| (cell blocks): normalized eigenvalue-sensitivity density; junction share = two
  junction cells; regions: pipe, riser base 10 %, riser middle, riser top 10 % (right, left energy and sensitivity).
Also the departure from normality of J (Henrici, relative): sqrt(||J||_F^2 - sum |lambda|^2) / ||J||_F.
Usage: r278_modal_sens.py OUT.json LIN.bin [K] [JLAG|JFULL]
"""
import json
import sys

import numpy as np
import scipy.linalg as sl

sys.path.insert(0, '/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123')
from linear_spectrum import read  # noqa: E402


def main():
    out, path = sys.argv[1], sys.argv[2]
    K = int(sys.argv[3]) if len(sys.argv) > 3 else 4
    key = sys.argv[4] if len(sys.argv) > 4 else 'JFULL'
    d = read(path)
    J = np.array(d[key.lower()] if key.lower() in d else d[key], dtype=float)
    n, npipe, om = d['n'], d['npipe'], d['omega_t']
    w, vl, vr = sl.eig(J, left=True, right=True)
    lam = w / om
    order = [i for i in np.argsort(-lam.real) if lam[i].imag >= 0][:K]
    nJ = np.linalg.norm(J, 2)
    henrici = np.sqrt(max(np.linalg.norm(J, 'fro') ** 2 - np.sum(np.abs(w) ** 2), 0.0)) / np.linalg.norm(J, 'fro')
    modes = []
    for i in order:
        x = vr[:, i] / np.linalg.norm(vr[:, i])
        y = vl[:, i] / np.linalg.norm(vl[:, i])
        res = np.linalg.norm(J @ x - w[i] * x) / (nJ * 1.0)
        yx = abs(np.vdot(y, x))
        e = np.abs(x.reshape(n, 3)) ** 2
        ec = e.sum(axis=0) / e.sum()
        ecell = e.sum(axis=1)
        top = [int(c) + 1 for c in np.argsort(-ecell)[:5]]
        sens = np.sqrt((np.abs(y.reshape(n, 3)) ** 2).sum(axis=1)) * np.sqrt(ecell)
        sens = sens / sens.sum()
        sj = float(sens[npipe - 1:npipe + 1].sum())
        nr = n - npipe
        m10 = max(1, nr // 10)
        el = (np.abs(y.reshape(n, 3)) ** 2).sum(axis=1)
        el = el / el.sum()
        er = ecell / ecell.sum()
        regions = {'pipe': (0, npipe), 'riser_base_10pct': (npipe, npipe + m10),
                   'riser_mid': (npipe + m10, n - m10), 'riser_top_10pct': (n - m10, n)}
        reg = {k: {'right': float(er[a:b].sum()), 'left': float(el[a:b].sum()), 'sens': float(sens[a:b].sum())}
               for k, (a, b) in regions.items()}
        modes.append({'re_1_s': float(lam[i].real), 'im_1_s': float(lam[i].imag),
                      'period_s': float(2 * np.pi / lam[i].imag) if lam[i].imag > 0 else None,
                      'residual_rel': float(res), 'kappa': float(1.0 / max(yx, 1e-300)),
                      'energy_pipe': float(ecell[:npipe].sum() / ecell.sum()),
                      'energy_components_U1_U2_U3': [float(v) for v in ec], 'top_cells': top,
                      'junction_sensitivity_share': sj, 'regions': reg})
    res = {'file': path, 'operator': key, 'cells': n, 'pipe_cells': npipe, 'norm2_1_s': float(nJ / om),
           'henrici_relative': float(henrici), 'modes': modes}
    json.dump(res, open(out, 'w'), indent=1)
    print(f"{key} n={n} ||J||={nJ/om:.3e} 1/s henrici_rel={henrici:.3e}")
    for m in modes:
        print(f"  {m['re_1_s']:+.4e} {m['im_1_s']:.4e} T={m['period_s']} res={m['residual_rel']:.1e} "
              f"kappa={m['kappa']:.2e} Epipe={m['energy_pipe']:.3f} U1/U2/U3={[round(v,3) for v in m['energy_components_U1_U2_U3']]} "
              f"top={m['top_cells']} sjunc={m['junction_sensitivity_share']:.3f}")
        print('     ' + ' '.join(f"{k}:R{v['right']:.2f}/L{v['left']:.2f}/S{v['sens']:.2f}" for k, v in m['regions'].items()))


if __name__ == '__main__':
    main()
