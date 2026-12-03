#!/usr/bin/env python3
"""R27.8 frente D (complemento técnico): papel do contorno superior no modo instável de OSC (J_FULL do lin.bin).

Para o modo mais à direita com Im > 0 (lambda, x direito, y esquerdo, unidades escaladas do solver):
  1. localização do autovetor direito no topo: fração de |x|^2 nas últimas k células (k = 1, 2, 5) e nos últimos
     10 % do riser; se a fração das últimas k CÉLULAS cai com o refino (camada de largura fixa em células), a
     localização é numérica; se a fração dos últimos 10 % do COMPRIMENTO se mantém, é física;
  2. sensibilidade do autovalor às linhas do operador da célula de saída (a que contém o contorno):
     d lambda / d eps com J_top(eps) = (1 + eps) J_top, = y_top^H J_top,: x / (y^H x)  (perturbação de 1a ordem),
     comparada com a das demais células (mediana) e com Re(lambda);
  3. verificação direta: autovalor recalculado com as linhas da célula de saída escaladas por 1 +/- 0,05.
Uso: r278_top_boundary.py LIN.bin [JFULL|JLAG] [MODE.csv]
  MODE.csv (opcional): por célula, |x|^2 normalizado e d lambda/d eps das linhas da célula (forma modal para gráficos).
"""
import sys

import numpy as np
import scipy.linalg as sl

sys.path.insert(0, '/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123')
from linear_spectrum import read  # noqa: E402


def lead(J, om):
    w, vl, vr = sl.eig(J, left=True, right=True)
    lam = w / om
    i = [k for k in np.argsort(-lam.real) if lam[k].imag > 0][0]
    return lam[i], vl[:, i], vr[:, i]


def main():
    path = sys.argv[1]
    key = sys.argv[2] if len(sys.argv) > 2 else 'JFULL'
    d = read(path)
    J = np.array(d[key.lower()] if key.lower() in d else d[key], dtype=float)
    n, npipe, om = d['n'], d['npipe'], d['omega_t']
    lam, y, x = lead(J, om)
    e = (np.abs(x.reshape(n, 3)) ** 2).sum(axis=1)
    e = e / e.sum()
    nr = n - npipe
    frac = {k: float(e[n - k:].sum()) for k in (1, 2, 5)}
    f10 = float(e[n - max(1, nr // 10):].sum())
    yx = np.vdot(y, x)
    dl = []
    for c in range(n):
        rows = slice(3 * c, 3 * c + 3)
        dl.append(np.vdot(y[rows], J[rows, :] @ x) / yx / om)
    dl = np.array(dl)
    top = dl[-1]
    med = float(np.median(np.abs(dl.real)))
    out = []
    for eps in (-0.05, 0.05):
        Jp = J.copy()
        Jp[3 * (n - 1):3 * n, :] *= 1 + eps
        lp, _, _ = lead(Jp, om)
        out.append((eps, lp))
    print(f"{path.rsplit('/', 1)[-1]} {key} n={n} npipe={npipe} lambda={lam.real:+.5e}{lam.imag:+.5e}i T={2*np.pi/lam.imag:.3f}s")
    print(f"  |x|^2 last 1/2/5 cells: {frac[1]:.4f} {frac[2]:.4f} {frac[5]:.4f}; last 10% of riser ({max(1, nr//10)} cells): {f10:.4f}")
    print(f"  dlambda/deps outlet-cell rows: {top.real:+.4e}{top.imag:+.4e}i 1/s; median |Re| other cells {med:.3e}; "
          f"Re ratio to Re(lambda) {top.real/lam.real:+.3f}")
    for eps, lp in out:
        print(f"  outlet rows x(1{eps:+.2f}): lambda={lp.real:+.5e}{lp.imag:+.5e}i  dRe={lp.real-lam.real:+.3e} "
              f"(1st order {eps*top.real:+.3e})")
    if len(sys.argv) > 3:
        with open(sys.argv[3], 'w') as f:
            f.write('cell,segment,x_norm,x2_frac,dlam_re,dlam_im\n')
            for c in range(n):
                seg, xn = ('pipe', (c + 0.5) / npipe) if c < npipe else ('riser', 1 + (c - npipe + 0.5) / nr)
                f.write(f'{c},{seg},{xn:.6f},{e[c]:.8e},{dl[c].real:.8e},{dl[c].imag:.8e}\n')


if __name__ == '__main__':
    main()
