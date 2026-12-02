#!/usr/bin/env python3
"""R27.6: reference values (mpmath, 40 digits, numerical derivatives) of the interfacial-stability margins for the Fortran
unit test tests/test_stratified_kh.f90. Independent of the Fortran implementation (stratified_kh_margins).

usage: r276_kh_fixtures.py RUN_DIR CURVE_TSV P1 [P2 ...]
  RUN_DIR: run with run_metadata.txt (fluid/geometry data); CURVE_TSV: output of r276_stratified_hyperbolicity.py curve;
  Pk: pressures (nondimensional) of the curve rows to export (nearest row).
Prints Fortran literals: alpha, rho_l, rho_g, u_l, u_g (SI), theta, then IKH, VKH, X_TD, hL/D, C_V, C_IV, F_RL, Re_l.
"""
import sys
import os
import mpmath as mp
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import r276_stratified_hyperbolicity as h  # noqa: E402

run_dir, curve = sys.argv[1], sys.argv[2]
m = h.Model(h.read_nml(run_dir + '/run_metadata.txt'))
rows = [l.rstrip('\n').split('\t') for l in open(curve) if not l.startswith('#')][1:]
th = mp.mpf('-3.4906585039886591E-02')
for ptxt in sys.argv[3:]:
    r = min(rows, key=lambda r: abs(float(r[0]) - float(ptxt)))
    p, a, ul, ug = mp.mpf(r[0]), mp.mpf(r[2]), mp.mpf(r[3]), mp.mpf(r[4])
    W = [a, p, ul, ug]
    st = m.stability(W, th)
    rel, reg = m.reynolds(W)
    si = [a, m.rho_l(p) * m.wr, m.rho_g(p) * m.wr, ul * m.wu, ug * m.wu, th]
    res = [st['dinv'], st['vkh'], st['xtd'], st['hD'], st['cv'], st['civ'], st['F_RL'], rel]
    print('  ! %s, p_nd = %s' % (os.path.basename(curve), mp.nstr(p, 17)))
    print('  s=[' + ','.join(mp.nstr(x, 17, min_fixed=-1, max_fixed=-1) + '_wp' for x in si) + ']')
    print('  r=[' + ','.join(mp.nstr(x, 17, min_fixed=-1, max_fixed=-1) + '_wp' for x in res) + ']')
