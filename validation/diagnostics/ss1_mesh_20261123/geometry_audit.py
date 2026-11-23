#!/usr/bin/env python3
"""P0.2 geometry audit across meshes from PRIMS-F checkpoints.

Usage: geometry_audit.py OUT.json LABEL=RUN_DIR [...]
Per mesh: sum of pipe/riser cell widths vs Lp/Lr, pipe inclination, riser
angle at cell centres vs the analytic catenary tan(theta) = s/CA (s = arc
length from the riser base), using Lr and CA from run_metadata.txt.
"""
import json, math, re, sys


def main():
    out = sys.argv[1]
    res = {}
    for arg in sys.argv[2:]:
        lab, run = arg.split('=', 1)
        meta = open(run + '/run_metadata.txt').read()
        m = re.search(r'Lr,CA,Cg,Gl,Gg,omega_P,omega_rho,omega_u:\s*(\S+)\s+(\S+)', meta)
        lr, ca = float(m.group(1)), float(m.group(2))
        L = open(run + '/checkpoint.dat').read().split('\n')
        h = L[1].split(); n, nd, npipe = int(h[0]), int(h[1]), int(h[2])
        rows = [l.split() for l in L[2:2 + n]][nd:n - nd]
        th = [float(r[2]) for r in rows]; w = [float(r[3]) * lr for r in rows]
        wp, wr = w[:npipe], w[npipe:]
        s = 0.0; err = 0.0
        for t, dw in zip(th[npipe:], wr):
            sc = s + dw / 2
            err = max(err, abs(t - math.atan(sc / ca)))
            s += dw
        r = dict(cells_pipe=npipe, cells_riser=len(wr), Lp_sum_m=sum(wp), Lr_sum_m=sum(wr), Lr_m=lr, CA_m=ca,
                 pipe_theta_deg=[math.degrees(min(th[:npipe])), math.degrees(max(th[:npipe]))],
                 riser_theta_deg=[math.degrees(min(th[npipe:])), math.degrees(max(th[npipe:]))],
                 max_abs_theta_minus_catenary_rad=err)
        res[lab] = r
        print(lab, json.dumps(r))
    json.dump(res, open(out, 'w'), indent=1)


if __name__ == '__main__':
    main()
