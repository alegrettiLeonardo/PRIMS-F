"""summary of a CRANFIELD run: usage cf_an.py RUN_DIR [t0]"""
import sys, csv, re


def num(s):
    s = s.strip()
    m = re.match(r'^([-+]?\d*\.?\d+)([-+]\d{3})$', s)  # Fortran 3-digit exponent without E
    return float(m.group(1) + 'e' + m.group(2)) if m else float(s)


d = sys.argv[1]; t0 = float(sys.argv[2]) if len(sys.argv) > 2 else -1
rows = list(csv.DictReader(open(d + '/cranfield.csv')))
rows = [{k: num(v) for k, v in r.items()} for r in rows if num(r['time_s']) >= t0]
st = dict(l.split('=', 1) for l in open(d + '/run_status.txt').read().splitlines() if '=' in l)
def rng(k, s=1.0):
    v = [r[k] * s for r in rows]
    return '%s [%.6g, %.6g]' % (k, min(v), max(v))
print(d.split('/')[-1], 'rows', len(rows), st.get('termination_reason'), 'reached', st.get('reached_time_s', '').strip())
print(' balance max |l|,|g| kg:', st.get('equipment_balance_max_abs_liquid_kg', '').strip(), st.get('equipment_balance_max_abs_gas_kg', '').strip())
for k, s in (('p_S104_Pa', 1e-5), ('p_S101_Pa', 1e-5), ('z_S104_m', 1), ('ml_V126_kg_s', 1), ('mg_line_kg_s', 1), ('mg_vent_kg_s', 1),
             ('yL', 1), ('yP', 1), ('inner_iterations', 1)):
    print(' ', rng(k, s))
rev = sum(1 for r in rows if r['mg_line_kg_s'] < 0)
satL = sum(1 for r in rows if r['uL'] in (0.0, 1.0)); satP = sum(1 for r in rows if r['uP'] in (0.0, 1.0))
print('  gas-line reversed steps', rev, '| level valve saturated steps', satL, '| vent saturated steps', satP)
