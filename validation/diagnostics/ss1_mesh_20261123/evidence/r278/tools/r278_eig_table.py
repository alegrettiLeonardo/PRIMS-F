#!/usr/bin/env python3
"""R27.8 P3: GLOBAL_EIGENVALUE_ANALYSIS.csv from linear_spectrum.py JSON outputs (one per case/mesh).

Usage: r278_eig_table.py OUT.csv NMODES SPEC.json [SPEC.json ...]
The run label is the JSON file name without '.spec.json' (e.g. L8_T3C17_N101). Rows: the NMODES rightmost
eigenvalues with Im >= 0 of J_LAG (lagged dissipation, the Newton operator) and J_FULL (full linearization).
"""
import csv
import json
import os
import sys


def main():
    out, nm, files = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
    rows = []
    for p in files:
        lab = os.path.basename(p).replace('.spec.json', '')
        with open(p) as f:
            js = json.load(f)
        for _, d in js.items():
            for op in ('JLAG', 'JFULL'):
                if op not in d:
                    continue
                for i, e in enumerate(d[op]['rightmost'][:nm]):
                    rows.append([lab, d.get('cells'), d.get('pipe_cells'), op, d[op]['n_unstable'], i + 1,
                                 f"{e['re_1_s']:.6e}", f"{e['im_1_s']:.6e}",
                                 f"{e['period_s']:.4f}" if e['im_1_s'] > 0 else 'inf',
                                 f"{e['energy_pipe']:.4f}", f"{e['energy_riser']:.4f}",
                                 'UNSTABLE' if e['re_1_s'] > 0 else 'STABLE',
                                 f"{d['steadiness_max_scaled_L']:.2e}", f"{d['lag_vs_full_rel']:.2e}"])
    with open(out, 'w', newline='') as f:
        w = csv.writer(f, lineterminator='\n')
        w.writerow(['run', 'cells', 'pipe_cells', 'operator', 'n_unstable', 'rank', 're_1_s', 'im_1_s', 'period_s',
                    'energy_pipe', 'energy_riser', 'mode_stability', 'steadiness_max_scaled_residual',
                    'lag_vs_full_rel'])
        w.writerows(rows)
    print(len(rows), 'rows')


if __name__ == '__main__':
    main()
