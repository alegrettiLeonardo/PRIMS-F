#!/usr/bin/env python3
"""R27.7: base-blocking events of a run (same blocking criterion as r277_classify5.py). usage: r277_cycle_events.py RUN_DIR"""
import sys, numpy as np
sys.path.insert(0, '/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r26/tools')
from r26_io import open_text, num
d = sys.argv[1]; print(d)
with open_text(d, 'monitor.csv') as f:
    h = f.readline().strip().split(','); m = np.array([[num(x) for x in l.split(',')[:len(h)]] for l in f if l.strip()])
c = {k: i for i, k in enumerate(h)}
t = m[:, c['time_s']]; mg_in = np.nanmean(m[:, c['mdot_g_in_kg_s']]); b = m[:, c['mdot_g_base_kg_s']] <= 1e-4 * mg_in
ed = np.flatnonzero(np.diff(b.astype(int)))
for i in ed: print(f"{'BLOCK' if b[i+1] else 'OPEN '} at {t[i+1]:8.3f} s  p_rb {m[i+1, c['p_riser_base_Pa']]/1e5:.3f} bar")
print('t_end', t[-1], 'p_rb max', m[:, c['p_riser_base_Pa']].max()/1e5)
