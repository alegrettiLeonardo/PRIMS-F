#!/usr/bin/env python3
"""R27.8 operational resources of finished runs (no extrapolation): wall, CPU, steps, rejections, junction-face cost,
NATURAL / REFINE / contraction counters, guard outcome, disk footprint.

usage: r278_resources.py OUT.csv RUN_DIR [RUN_DIR ...]
Runs without run_status.txt and without OPERATOR_TERMINATED.txt are reported as RUNNING and skipped.
"""
import csv, os, sys


def status(rd):
    st = {}
    p = f'{rd}/run_status.txt'
    if os.path.exists(p):
        for line in open(p):
            if '=' in line:
                k, v = line.split('=', 1)
                st[k.strip()] = v.split()
    return st


def last_step(rd):
    with open(f'{rd}/steps.csv') as f:
        hdr = next(f).strip().split(',')
        last = None
        for line in f:
            last = line
    return dict(zip(hdr, last.strip().split(','))) if last else {}


def du(rd):
    return sum(os.path.getsize(os.path.join(rd, f)) for f in os.listdir(rd) if os.path.isfile(os.path.join(rd, f)))


def main():
    out = sys.argv[1]
    rows = []
    for rd in sys.argv[2:]:
        run = os.path.basename(rd.rstrip('/'))
        st = status(rd)
        if not st and not os.path.exists(f'{rd}/OPERATOR_TERMINATED.txt'):
            print('skip (running or empty):', run)
            continue
        ls = last_step(rd)
        t = float(ls.get('time_s', 'nan'))
        wall = float(ls.get('wall_total_s', 'nan'))
        cpu = float(ls.get('cpu_total_s', 'nan'))
        term = st.get('termination_reason', ['COST_STAGNATION'])[0]
        nat = st.get('frozen_recovery_retries_accepts_refusals', ['', '', ''])
        ref = st.get('acoustic_curve_refine_raises_steps_resolves_maxmult', ['', '', '', ''])
        con = st.get('acoustic_curve_step_contractions_and_parts', ['', ''])
        rows.append({
            'run': run, 'termination': term, 'status': st.get('status', [''])[0], 't_end_s': f'{t:.3f}',
            'wall_s': f'{wall:.0f}', 'cpu_s': f'{cpu:.0f}', 'wall_per_sim_s': f'{wall / t:.2f}' if t > 0 else '',
            'accepted_steps': ls.get('step', ''), 'rejected_steps': ls.get('rejected_steps_total', ''),
            'newton_iterations': ls.get('newton_iterations_total', ''),
            'junction_face_cpu_s': st.get('junction_face_cpu_s', [''])[0],
            'junction_face_solves': st.get('junction_face_solves_total', [''])[0],
            'natural_retries': nat[0], 'natural_accepts': nat[1] if len(nat) > 1 else '',
            'natural_refusals': nat[2] if len(nat) > 2 else '',
            'refine_raises': ref[0], 'refine_maxmult': ref[3] if len(ref) > 3 else '',
            'contractions': con[0], 'contract_parts': con[1] if len(con) > 1 else '',
            'disk_MB': f'{du(rd) / 1e6:.0f}'})
    with open(out, 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()), lineterminator='\n')
        w.writeheader()
        w.writerows(rows)
    for r in rows:
        print(' | '.join(r[k] for k in ('run', 'termination', 't_end_s', 'wall_s', 'wall_per_sim_s', 'accepted_steps',
                                         'rejected_steps', 'junction_face_cpu_s', 'natural_retries', 'natural_accepts',
                                         'refine_raises', 'contractions', 'disk_MB')))


if __name__ == '__main__':
    main()
