"""Round 27 (P4.4): negative and positive tests of the pre-run domain guard (scripts/domain_guard.py).
Base deck: the effective deck of the R26 map case T3C02 (SS1, inside the R26 domain), stored as a fixture."""
import json, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GUARD = ROOT / 'scripts' / 'domain_guard.py'
BASE = (ROOT / 'tests' / 'fixtures' / 'domain_guard' / 'M26_T3C02.nml').read_text()

def run(text, tmp_path, mode='enforce'):
    deck = tmp_path / 'deck.nml'; deck.write_text(text); out = tmp_path / 'rep.json'
    p = subprocess.run([sys.executable, str(GUARD), str(deck), '--mode', mode, '--json', str(out)], capture_output=True, text=True)
    return p.returncode, json.loads(out.read_text())

def sub(text, key, value):
    """replace key=value in the namelist BODY only (the provenance comment lines above &PARAMS also mention keys)"""
    i = text.index('&')
    head, body = text[:i], text[i:]
    body = '\n'.join(l for l in body.splitlines())
    new, n = re.subn(rf'(?i)(?<![\w]){key}\s*=\s*(\'[^\']*\'|[^,\s/]+)', f'{key}={value}', body, count=1)
    if n == 0:
        new = re.sub(r'/\s*$', f', {key}={value} /', body.rstrip())
    return head + new

def cats(rep):
    return {(f['category'], f['parameter'].lower()) for f in rep['findings']}

def test_base_deck_accepted(tmp_path):
    rc, rep = run(BASE, tmp_path)
    assert rc == 0 and rep['verdict'] == 'ACCEPT', rep['findings']

def test_low_liquid_flow_outside_domain(tmp_path):
    rc, rep = run(sub(BASE, 'jl', '0.1'), tmp_path)
    assert rc == 3 and rep['verdict'] == 'OUTSIDE_QUALIFIED_DOMAIN'
    assert ('OUTSIDE_QUALIFIED_DOMAIN', 'jl,jg') in cats(rep)

def test_warn_mode_does_not_refuse(tmp_path):
    rc, rep = run(sub(BASE, 'jl', '0.1'), tmp_path, mode='warn')
    assert rc == 0 and rep['verdict'] == 'OUTSIDE_QUALIFIED_DOMAIN'

def test_other_diameter_outside_domain(tmp_path):
    rc, rep = run(sub(BASE, 'D', '0.1'), tmp_path)
    assert rc == 3 and ('OUTSIDE_QUALIFIED_DOMAIN', 'd') in cats(rep)

def test_chexal_riser_outside_domain(tmp_path):
    rc, rep = run(sub(BASE, 'closure_riser', '5'), tmp_path)
    assert rc == 3 and ('OUTSIDE_QUALIFIED_DOMAIN', 'closure_riser') in cats(rep)

def test_omitted_closure_is_solver_default_chexal(tmp_path):
    i = BASE.index('&')
    text = BASE[:i] + re.sub(r'(?i)(?<![\w])closure_riser\s*=\s*[^,\s/]+\s*,?', '', BASE[i:])
    rc, rep = run(text, tmp_path)
    assert rc == 3 and ('OUTSIDE_QUALIFIED_DOMAIN', 'closure_riser') in cats(rep)

def test_gas_bound_outside_domain(tmp_path):
    rc, rep = run(sub(BASE, 'gas_flux_bound_speed', "'GAS'"), tmp_path)
    assert rc == 3 and ('OUTSIDE_QUALIFIED_DOMAIN', 'gas_flux_bound_speed') in cats(rep)

def test_fine_mesh_not_qualified(tmp_path):
    rc, rep = run(sub(sub(BASE, 'nodes', '401'), 'n_riser', '401'), tmp_path)
    assert rc == 3 and ('OUTSIDE_QUALIFIED_DOMAIN', 'nodes') in cats(rep)

def test_large_time_step_not_qualified(tmp_path):
    rc, rep = run(sub(BASE, 'dt_max_s', '0.25'), tmp_path)
    assert rc == 3 and ('OUTSIDE_QUALIFIED_DOMAIN', 'dt_max_s') in cats(rep)

def test_negative_pressure_invalid(tmp_path):
    rc, rep = run(sub(BASE, 'Ps', '-1.0'), tmp_path)
    assert rc == 2 and rep['verdict'] == 'INVALID_INPUT' and ('INVALID_INPUT', 'ps') in cats(rep)

def test_negative_inlet_flow_invalid(tmp_path):
    rc, rep = run(sub(BASE, 'jg', '-0.1'), tmp_path)
    assert rc == 2 and ('INVALID_INPUT', 'jg') in cats(rep)

def test_reservoir_without_composition_invalid(tmp_path):
    rc, rep = run(sub(BASE, 'outlet_backflow', "'RESERVOIR'"), tmp_path)
    assert rc == 2 and ('INVALID_INPUT', 'outlet_reservoir_alpha') in cats(rep)

def test_reservoir_with_composition_is_valid_but_outside(tmp_path):
    rc, rep = run(sub(sub(BASE, 'outlet_backflow', "'RESERVOIR'"), 'outlet_reservoir_alpha', '0.5'), tmp_path)
    assert rc == 3 and rep['verdict'] == 'OUTSIDE_QUALIFIED_DOMAIN' and ('OUTSIDE_QUALIFIED_DOMAIN', 'outlet_backflow') in cats(rep)

def test_non_finite_invalid(tmp_path):
    rc, rep = run(sub(BASE, 'D', 'NaN'), tmp_path)
    assert rc == 2 and ('INVALID_INPUT', 'd') in cats(rep)

def test_findings_are_actionable(tmp_path):
    rc, rep = run(sub(BASE, 'jl', '0.1'), tmp_path)
    for f in rep['findings']:
        assert f['parameter'] and f['admissible'] is not None and f['reason'] and f['reference']
