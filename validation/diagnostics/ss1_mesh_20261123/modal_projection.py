#!/usr/bin/env python3
"""P0.4 (round 8): projection of the physical initial perturbation on the unstable modes.

Usage: modal_projection.py OUT.json N:LINA.bin:U_base.txt:U_pert.txt[:label] ...

dU = U_pert - U_base (both initial_u_files of the same mesh). With J v_k = lam_k v_k and
left vectors w_k (w_k^H J = lam_k w_k^H), dU = sum_k c_k v_k with c_k = w_k^H dU / (w_k^H v_k).
To compare meshes, each right eigenvector is normalized in the mesh-independent norm
||v||^2 = sum_i ds_i |v_i / scale_i|^2 (ds in m, solver scales), with the phase fixed so
that the inlet-pressure-like component (U1 of the first pipe cell... here: the largest
scaled entry) is real positive; the modal amplitude a_k = c_k ||v_k|| is then comparable
across meshes. Modes are identified by frequency (Im lambda) near the tracked families.
"""
import json, sys
import numpy as np
import scipy.linalg as sla
sys.path.insert(0, __import__('os').path.dirname(__file__))
from spectral_audit import read_analytic, SC_FLOOR

TARGET_IM = [0.126, 0.563, 0.952]   # rad/s: families 1-3 (spectral audit, round 8)


def main():
    out = sys.argv[1]; res = []
    cache = {}
    for arg in sys.argv[2:]:
        parts = arg.split(':')
        n, lin, ub, up = parts[:4]; lab = parts[4] if len(parts) > 4 else ''
        if lin not in cache:
            d = read_analytic(lin)
            w, VL, VR = sla.eig(d['J'], left=True, right=True)
            cache[lin] = (d, w / d['om_t'], VL, VR)
        d, lam, VL, VR = cache[lin]
        U0 = np.loadtxt(ub); U1 = np.loadtxt(up)
        dU = (U1 - U0).ravel()
        sc = np.maximum(np.abs(d['U']), SC_FLOOR).ravel()
        ds = np.repeat(d['width'] * d['Lr'], 3)
        row = dict(mesh=int(n), label=lab, base=ub, pert=up, dU_norm=float(np.sqrt(np.sum(ds * (dU / sc) ** 2))), modes=[])
        for tim in TARGET_IM:
            cand = [i for i in range(len(lam)) if lam[i].imag > 0]
            k = min(cand, key=lambda i: abs(lam[i].imag - tim))
            v = VR[:, k]; wl = VL[:, k]
            nv = np.sqrt(np.sum(ds * np.abs(v / sc) ** 2))
            j = np.argmax(np.abs(v / sc)); ph = v[j] / abs(v[j])
            vn = v / (nv * ph)
            c = np.vdot(wl, dU) / np.vdot(wl, vn)
            row['modes'].append(dict(lam_re=float(lam[k].real), lam_im=float(lam[k].imag), amp_abs=float(abs(c)),
                                     amp_phase_deg=float(np.degrees(np.angle(c)))))
        res.append(row)
        print('N%-4s %-8s ||dU||=%.4e  ' % (n, lab, row['dU_norm']) +
              '  '.join('mode(%.3f): |a|=%.4e ph=%7.2f' % (m['lam_im'], m['amp_abs'], m['amp_phase_deg']) for m in row['modes']))
    json.dump(res, open(out, 'w'), indent=1)


if __name__ == '__main__':
    main()
