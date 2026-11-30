"""Round 21: temporal order of backward Euler and BDF2 on fixed-step fixtures.

usage: r21_temporal_order.py OUT.json RUNS_DIR PREFIX [PREFIX ...]

For every prefix (e.g. G1, G2, G3) the runs PREFIX_{BE,BDF2}_dt{dt} must exist. The reference is the
BDF2 run with the smallest step. Errors at the final time:
  e_U   = max over PHYSICAL cells (ghost cells excluded) and components of |U - U_ref| / (max |U_ref| of the component)
  e_p   = |p_in - p_in,ref| (Pa), inlet pressure of the last monitor row
  e_x   = |x_front - x_front,ref| (m) when a front is tracked at the end (pipe front, then riser head)
Observed order between consecutive steps: log2(e(dt) / e(dt/2)). Also reported: accepted steps of each
method, BDF2 steps, backward-Euler steps of the BDF2 run and the reasons (start, events, positivity).
"""
import csv, json, math, os, re, sys

_E3 = re.compile('(?<=[0-9])([+-][0-9]{3})[ ]*$')


def num(x):
    try:
        return float(x)
    except ValueError:
        return float(_E3.sub(lambda m: 'E' + m.group(1), x.strip()))


def ckpt(d):
    """conservative state of the PHYSICAL cells (ghost cells excluded; count read from the header)"""
    rows = []; nd = None; ncell = None
    for l in open(os.path.join(d, 'checkpoint.dat')):
        if l.startswith('#'):
            continue
        p = l.split()
        if nd is None:
            ncell, nd = int(p[0]), int(p[1]); continue
        if len(p) >= 7 and nd < int(p[0]) <= ncell - nd:
            u = [num(p[4]), num(p[5]), num(p[6])]
            if len(p) >= 8:
                u[0] += num(p[7])
            rows.append(u)
    return rows


def last(d, f, col):
    with open(os.path.join(d, f)) as fh:
        r = csv.reader(fh); h = [c.strip() for c in next(r)]; k = h.index(col); v = None
        for l in r:
            try:
                v = num(l[k])
            except (ValueError, IndexError):
                pass
    return v


def status(d):
    st = {}
    for l in open(os.path.join(d, 'run_status.txt')):
        if '=' in l:
            a, b = l.split('=', 1); st[a.strip()] = b.strip()
    return st


def front_pos(d):
    out = {}
    for f, cell, pos in (('front.csv', 'front_cell_from_junction', 'front_position_m'), ('riser_front.csv', 'head_cell_from_junction', 'head_position_m')):
        p = os.path.join(d, f)
        if os.path.isfile(p):
            c = last(d, f, cell); x = last(d, f, pos)
            out[f] = x if c and c > 0 else None
    return out


def main():
    out = {}
    R = sys.argv[2]
    for pre in sys.argv[3:]:
        runs = {}
        for name in os.listdir(R):
            m = re.match(r'%s_(BE|BDF2)_dt([0-9.]+)$' % pre, name)
            if m and os.path.isfile(os.path.join(R, name, 'run_status.txt')):
                runs[(m.group(1), float(m.group(2)))] = os.path.join(R, name)
        if not runs:
            continue
        dts = sorted({k[1] for k in runs})
        ref = runs.get(('BDF2', dts[0]))
        if ref is None or status(ref).get('termination_reason') != 'COMPLETED':
            out[pre] = {'note': 'reference missing or not completed'}; continue
        U0 = ckpt(ref); sc = [max(abs(u[k]) for u in U0) for k in range(3)]
        p0 = last(ref, 'monitor.csv', 'p_in_Pa'); x0 = front_pos(ref)
        res = {'reference': os.path.basename(ref), 'methods': {}}
        for meth in ('BE', 'BDF2'):
            rows = []
            for dt in dts[1:] if meth == 'BDF2' else dts:
                d = runs.get((meth, dt))
                if d is None:
                    continue
                st = status(d)
                ok = st.get('termination_reason') == 'COMPLETED'
                row = {'dt': dt, 'run': os.path.basename(d), 'completed': ok, 'accepted_steps': int(st.get('accepted_steps', 0)),
                       'rejected_steps': int(st.get('rejected_steps', 0)), 'bdf2_steps': st.get('bdf2_steps'), 'bdf2_be_steps': st.get('bdf2_be_steps'),
                       'bdf2_event_restarts': st.get('bdf2_event_restarts'), 'bdf2_positivity_restarts': st.get('bdf2_positivity_restarts')}
                if ok:
                    U = ckpt(d)
                    row['e_U'] = max(abs(U[i][k] - U0[i][k]) / sc[k] for i in range(len(U0)) for k in range(3))
                    row['e_p_Pa'] = abs(last(d, 'monitor.csv', 'p_in_Pa') - p0)
                    xf = front_pos(d)
                    for f in xf:
                        if xf[f] is not None and x0.get(f) is not None:
                            row['e_x_' + f.split('.')[0] + '_m'] = abs(xf[f] - x0[f])
                rows.append(row)
            for a, b in zip(rows, rows[1:]):
                for q in ('e_U', 'e_p_Pa', 'e_x_front_m', 'e_x_riser_front_m'):
                    if q in a and q in b and a[q] > 0 and b[q] > 0:
                        b['order_' + q] = math.log(a[q] / b[q]) / math.log(a['dt'] / b['dt'])
            res['methods'][meth] = rows
        out[pre] = res
        print('== %s (reference %s)' % (pre, res['reference']))
        for meth, rows in res['methods'].items():
            for r in rows:
                print('  %-4s dt=%-9g steps %5d (BDF2 %s, BE %s, positivity fallbacks %s) e_U=%s order %s | e_p=%s Pa order %s | e_x=%s order %s' % (
                    meth, r['dt'], r['accepted_steps'], r['bdf2_steps'], r['bdf2_be_steps'], r['bdf2_positivity_restarts'],
                    ('%.3e' % r['e_U']) if 'e_U' in r else '-', ('%.2f' % r['order_e_U']) if 'order_e_U' in r else '-',
                    ('%.3e' % r['e_p_Pa']) if 'e_p_Pa' in r else '-', ('%.2f' % r['order_e_p_Pa']) if 'order_e_p_Pa' in r else '-',
                    ('%.3e' % r.get('e_x_front_m', r.get('e_x_riser_front_m', float('nan')))) if ('e_x_front_m' in r or 'e_x_riser_front_m' in r) else '-',
                    ('%.2f' % r.get('order_e_x_front_m', r.get('order_e_x_riser_front_m', float('nan')))) if ('order_e_x_front_m' in r or 'order_e_x_riser_front_m' in r) else '-'))
    json.dump(out, open(sys.argv[1], 'w'), indent=1)


main()
