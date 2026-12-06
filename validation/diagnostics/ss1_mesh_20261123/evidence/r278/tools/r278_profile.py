#!/usr/bin/env python3
"""R27.8 P6.6: profiling table of the pre-registered PFR_/PFK_ runs (q22), measured values only (no extrapolation).

For each run: termination, wall and CPU (run_status.txt), max RSS and context switches (/usr/bin/time -v report
<runs>/<id>.time), accepted steps and rejections (run_status.txt), Newton iterations, junction-face CPU and its share,
cost per accepted step, INTEGRAL curve counters.
usage: r278_profile.py OUT.csv RUNS_DIR ID [ID ...]
"""
import csv, os, sys


def kv(path):
    d = {}
    for line in open(path):
        if '=' in line:
            k, v = line.split('=', 1)
            d[k.strip()] = v.split()
    return d


def timev(path):
    d = {}
    if os.path.exists(path):
        for line in open(path):
            if ':' in line:
                k, v = line.rsplit(':', 1) if 'Elapsed' not in line else line.split(': ', 1)
                d[k.strip()] = v.strip()
    return d


out, runs, ids = sys.argv[1], sys.argv[2], sys.argv[3:]
rows = []
for i in ids:
    st = kv(f'{runs}/{i}/run_status.txt')
    tv = timev(f'{runs}/{i}.time')
    g = lambda k, j=0: st[k][j] if k in st and len(st[k]) > j else ''
    acc = int(g('accepted_steps') or 0)
    wall = float(g('wall_seconds') or 'nan'); cpu = float(g('cpu_seconds') or 'nan')
    jf = float(g('junction_face_cpu_s') or 'nan')
    rows.append(dict(
        run=i, binary={'PFR': 'prims_f_r278_k (K_R)', 'PFK': 'prims_f_r278_a (K)'}.get(i[:3], ''),
        termination=g('termination_reason'), reached_s=g('reached_time_s'),
        wall_s=f'{wall:.2f}', cpu_s=f'{cpu:.2f}', maxrss_MB=f"{int(tv.get('Maximum resident set size (kbytes)', '0')) / 1024:.1f}",
        vol_ctx=tv.get('Voluntary context switches', ''), invol_ctx=tv.get('Involuntary context switches', ''),
        accepted=acc, rejected=g('rejected_steps'), newton=g('newton_iterations_total'),
        s_per_step=f'{wall / acc:.5f}' if acc else '', junction_cpu_s=f'{jf:.2f}',
        junction_share=f'{jf / cpu:.3f}' if cpu == cpu and cpu > 0 else '',
        curves_and_switches=' '.join(st.get('acoustic_integral_curves_and_located_switches', [])),
        contractions=' '.join(st.get('acoustic_curve_step_contractions_and_parts', []))))
with open(out, 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator='\n')
    w.writeheader(); w.writerows(rows)
for r in rows:
    print(' '.join(f'{k}={v}' for k, v in r.items()))
