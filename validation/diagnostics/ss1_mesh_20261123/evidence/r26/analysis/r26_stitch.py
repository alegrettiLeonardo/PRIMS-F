#!/usr/bin/env python3
"""R26: stitch a run killed by the guard and its checkpoint resume into one analysis directory (no solver data
changed): for every time-series CSV, the rows of the original run with time < t_resume (first time written by the
resumed run) followed by all rows of the resumed run; status/metadata of the resumed run; STITCH.txt records the
sources and t_resume. The resume restarts bitwise from a complete restart file (resume26.sh checks the end marker), so
the stitched series is the uninterrupted run up to the restart-file granularity.
usage: r26_stitch.py ORIG_DIR RESUMED_DIR OUT_DIR"""
import gzip, os, shutil, sys

o, r, out = sys.argv[1:4]
os.makedirs(out, exist_ok=True)


def opn(d, n):
    p = os.path.join(d, n)
    if os.path.exists(p): return open(p)
    if os.path.exists(p + '.gz'): return gzip.open(p + '.gz', 'rt')
    return None


def tcol(h):
    h = h.strip().split(',')
    return h.index('time_s') if 'time_s' in h else None


f = opn(r, 'monitor.csv'); h = f.readline(); k = tcol(h)
t_res = float(f.readline().split(',')[k]); f.close()
log = [f'original {o}', f'resumed  {r}', f't_resume (first monitor time of the resumed run) {t_res!r}']
for n in ('monitor.csv', 'front.csv', 'riser_front.csv', 'steps.csv', 'global_balance.csv', 'junction_transmission.csv',
          'momentum_ledger.csv', 'conservation.csv', 'fields.csv', 'gas_flux_limiter.csv', 'boundary_conditions.csv'):
    a, b = opn(o, n), opn(r, n)
    if a is None or b is None:
        log.append(f'{n}: skipped (missing in {"original" if a is None else "resumed"})'); continue
    ha, hb = a.readline(), b.readline()
    if ha.strip() != hb.strip():
        log.append(f'{n}: header differs, skipped'); continue
    k = tcol(ha); na = nb = 0
    with open(os.path.join(out, n), 'w') as g:
        g.write(ha)
        for l in a:
            try: t = float(l.split(',')[k])
            except (ValueError, IndexError): continue
            if t < t_res - 1e-9: g.write(l); na += 1
        for l in b:
            g.write(l); nb += 1
    log.append(f'{n}: {na} rows original + {nb} rows resumed')
for n in ('run_status.txt', 'run_metadata.txt', 'closure_contract.txt'):
    if os.path.exists(os.path.join(r, n)): shutil.copy(os.path.join(r, n), out)
open(os.path.join(out, 'STITCH.txt'), 'w').write('\n'.join(log) + '\n')
print('\n'.join(log))
