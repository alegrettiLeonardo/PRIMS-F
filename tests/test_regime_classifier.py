"""Round 27 (P0.4): qualification of the FROZEN R26 regime classifier (evidence/r26/tools/r26_classify.py, criteria
sha256 abfcc863...) on synthetic run directories whose regime is known by construction. The classifier is imported,
never modified. Each synthetic case writes monitor.csv (the columns the classifier reads) and run_status.txt.
Definitions (Balino, Burr & Nemoto 2010, p. 643-644 after Wordsworth et al. 1998; p. 656-657): SS1 = base blocked in
every cycle and liquid slug length L_s >= riser length s_t; SS2 = blocked, L_s < s_t; SS3 = limit cycle without
blocking; OSCILLATORY = unstable without an established cycle by t_cap; a stopped run is never STABLE."""
import importlib.util, json, math, sys
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT / 'validation' / 'diagnostics' / 'ss1_mesh_20261123' / 'evidence' / 'r26' / 'tools'
sys.path.insert(0, str(TOOLS))
spec = importlib.util.spec_from_file_location('r26_classify', TOOLS / 'r26_classify.py')
rc = importlib.util.module_from_spec(spec); spec.loader.exec_module(rc)

COLS = ['time_s', 'p_riser_base_Pa', 'mdot_g_in_kg_s', 'mdot_g_base_kg_s', 'jl_out_m_s', 'Ml_riser_kg']
MG = 2.0e-4          # inlet gas mass flow (kg/s)
ST = 12.5463         # riser length s_t (m)

def write_run(tmp, name, t, pb, mgb, jl, ml, term='COMPLETED', status=0, extra=''):
    d = tmp / name; d.mkdir()
    with open(d / 'monitor.csv', 'w') as f:
        f.write(','.join(COLS) + '\n')
        for row in zip(t, pb, np.full_like(t, MG), mgb, jl, ml):
            f.write(','.join(f'{x:.10e}' for x in row) + '\n')
    (d / 'run_status.txt').write_text(f'status={status}\nreached_time_s={t[-1]}\ntermination_reason={term}\n{extra}')
    return d

def cycle_run(tmp, name, T=80.0, tend=1200.0, block_frac=0.4, Ls=20.0, amp=0.3, grow=0.0):
    """severe-slugging-like cycle: P_b rises while the base is blocked (gas flow 0), the riser top delivers liquid at
    jl so that its integral over the blocked interval equals Ls; blowdown drops P_b"""
    t = np.arange(0.0, tend, 0.25)
    ph = (t % T) / T
    tb = block_frac * T
    pb = 2.0e5 + amp * 1e5 * np.where(ph < block_frac, ph / block_frac, 1 - (ph - block_frac) / (1 - block_frac)) * (1 + grow * t)
    blocked = ph < block_frac
    mgb = np.where(blocked, 0.0, MG * 1.5)
    jl = np.where(blocked, Ls / tb, 0.2)
    ml = 10.0 - 4.0 * np.sin(np.pi * ph) ** 2
    return write_run(tmp, name, t, pb, mgb, jl, ml)

def cls(d):
    return rc.classify(str(d))

def test_criteria_hash_is_the_frozen_one():
    frozen = json.loads((ROOT / 'validation' / 'diagnostics' / 'ss1_mesh_20261123' / 'evidence' / 'r26' / 'criteria' / 'CRITERIA_R26.json').read_text())
    assert rc.crit_hash() == frozen['criteria_sha256']

def test_stable(tmp_path):
    t = np.arange(0.0, 1200.0, 0.25)
    d = write_run(tmp_path, 'stable', t, 2.0e5 + 50 * np.exp(-t / 50) * np.sin(t), np.full_like(t, MG), np.full_like(t, 0.3), np.full_like(t, 8.0))
    assert cls(d)['category'] == 'STABLE'

def test_ss1(tmp_path):
    r = cls(cycle_run(tmp_path, 'ss1', Ls=1.6 * ST))
    assert r['category'] == 'SS1' and abs(r['T_mean'] - 80.0) < 0.5 and r['L_s_mean'] >= ST

def test_ss2(tmp_path):
    r = cls(cycle_run(tmp_path, 'ss2', Ls=0.5 * ST))
    assert r['category'] == 'SS2' and r['L_s_mean'] < ST

def test_ss3_no_blocking(tmp_path):
    d = cycle_run(tmp_path, 'ss3', block_frac=0.4)
    # remove blocking: gas always crosses the base
    lines = (d / 'monitor.csv').read_text().splitlines()
    out = [lines[0]]
    for l in lines[1:]:
        v = l.split(','); v[3] = f'{MG * 1.2:.10e}'; out.append(','.join(v))
    (d / 'monitor.csv').write_text('\n'.join(out) + '\n')
    assert cls(d)['category'] == 'SS3'

def test_growing_oscillation_is_not_a_limit_cycle(tmp_path):
    r = cls(cycle_run(tmp_path, 'grow', tend=3700.0, grow=2e-3))
    assert r['category'] == 'OSCILLATORY'

def test_short_run_is_indeterminate(tmp_path):
    r = cls(cycle_run(tmp_path, 'short', tend=300.0))
    assert r['category'] == 'INDETERMINATE'

def test_mixed_blocking_is_indeterminate(tmp_path):
    d = cycle_run(tmp_path, 'mixed', tend=1200.0)
    lines = (d / 'monitor.csv').read_text().splitlines(); out = [lines[0]]
    for l in lines[1:]:
        v = l.split(','); t = float(v[0])
        if int(t // 80.0) % 2 == 1: v[3] = f'{MG * 1.2:.10e}'   # every other cycle unblocked
        out.append(','.join(v))
    (d / 'monitor.csv').write_text('\n'.join(out) + '\n')
    assert cls(d)['category'] == 'INDETERMINATE'

def test_stopped_run_is_never_stable(tmp_path):
    t = np.arange(0.0, 400.0, 0.25)
    d = write_run(tmp_path, 'stop', t, np.full_like(t, 2.0e5), np.full_like(t, MG), np.full_like(t, 0.3), np.full_like(t, 8.0),
                  term='PREPARE_DISSIPATION', status=9623)
    r = cls(d)
    assert r['category'] == 'NUMERICAL_FAILURE'

def test_constitutive_stop(tmp_path):
    t = np.arange(0.0, 400.0, 0.25)
    d = write_run(tmp_path, 'chexal', t, np.full_like(t, 2.0e5), np.full_like(t, MG), np.full_like(t, 0.3), np.full_like(t, 8.0),
                  term='NEWTON_GLOBALIZATION_FAILURE', status=6000, extra='last_rejection_reason=CHEXAL_1071\n')
    assert cls(d)['category'] == 'CONSTITUTIVE_LIMIT'

def test_domain_monitor_stop_is_not_stable(tmp_path):
    """R27 run-time guard: a run stopped by domain_monitor='STOP' is a domain verdict, never STABLE"""
    t = np.arange(0.0, 400.0, 0.25)
    d = write_run(tmp_path, 'dom', t, np.full_like(t, 2.0e5), np.full_like(t, MG), np.full_like(t, 0.3), np.full_like(t, 8.0),
                  term='OUTSIDE_QUALIFIED_DOMAIN', status=9951)
    assert cls(d)['category'] in ('CONSTITUTIVE_LIMIT', 'NUMERICAL_FAILURE') and cls(d)['category'] != 'STABLE'

def test_period_is_measured_between_pressure_minima(tmp_path):
    for T in (35.0, 80.0, 150.0):
        r = cls(cycle_run(tmp_path, f'T{int(T)}', T=T, tend=max(1200.0, 14 * T), Ls=1.6 * ST))
        assert abs(r['T_mean'] - T) <= 0.5, (T, r.get('T_mean'))
