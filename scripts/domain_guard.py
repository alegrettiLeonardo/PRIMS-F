#!/usr/bin/env python3
"""Round 27 (P4.4): pre-run domain guard of a PRIMS-F deck.

usage: domain_guard.py DECK.nml [--domain DOMAIN.json] [--mode enforce|warn] [--json OUT.json]

Reads the namelist deck (the effective deck written by run_preflight / make_deck, or any &PARAMS deck) and classifies it:
  INVALID_INPUT             the data are inconsistent or non-physical (no run can be meaningful)      exit 2
  OUTSIDE_QUALIFIED_DOMAIN  the data are valid but outside the domain demonstrated by the qualification
                            (geometry, fluids, flow rates, pressure, closures, numerics)               exit 3 (enforce) / 0 (warn)
  ACCEPT                    inside the declared domain                                                 exit 0
The domain is data (DOMAIN.json, versioned with its sources); nothing is inferred here. Every finding names the
parameter, its value, the admissible set and the reference of the limit. The guard never edits a deck.
"""
import json, math, re, sys, argparse, os

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_DOMAIN = os.path.join(HERE, '..', 'validation', 'domain', 'CATENARY_V1_DOMAIN.json')

def parse_namelist(text):
    """key=value pairs of a Fortran namelist (strings, logicals, numbers; repeated keys: last wins). Comments '!'."""
    body = []
    for line in text.splitlines():
        q = False; out = ''
        for ch in line:
            if ch == "'": q = not q
            if ch == '!' and not q: break
            out += ch
        body.append(out)
    s = ' '.join(body)
    s = re.sub(r'^\s*&\w+', '', s.strip()); s = re.sub(r'/\s*$', '', s.strip())
    vals = {}
    for m in re.finditer(r"(\w+)\s*=\s*('(?:[^']|'')*'|[^,=]+?)(?=\s*,?\s*\w+\s*=|\s*,?\s*$)", s):
        k, v = m.group(1).lower(), m.group(2).strip().rstrip(',').strip()
        if v.startswith("'"):
            vals[k] = v[1:-1].replace("''", "'").strip()
        elif v.lower() in ('.true.', 't', '.t.'):
            vals[k] = True
        elif v.lower() in ('.false.', 'f', '.f.'):
            vals[k] = False
        else:
            try:
                vals[k] = float(v.lower().replace('d', 'e'))
            except ValueError:
                vals[k] = v
    return vals

def finding(cat, par, val, adm, why, ref):
    return {'category': cat, 'parameter': par, 'value': val, 'admissible': adm, 'reason': why, 'reference': ref}

def check(deck, dom):
    F = []
    num = lambda k, d=None: deck.get(k, d)
    # ---------------- INVALID_INPUT: physical consistency, independent of any qualification ----------------
    for k in ('d', 'x', 'z', 'lp', 'rho_l0', 'cl', 'mu_l', 'mu_g', 'g', 'ps', 'tgas', 'dt_max_s', 'tol_res', 'time_dim'):
        v = num(k)
        if v is None: continue
        if not isinstance(v, float) or not math.isfinite(v) or v <= 0:
            F.append(finding('INVALID_INPUT', k, v, '> 0, finite', 'must be a positive finite number', 'physics'))
    for k in ('jl', 'jg'):
        v = num(k)
        if v is not None and (not isinstance(v, float) or not math.isfinite(v) or v < 0):
            F.append(finding('INVALID_INPUT', k, v, '>= 0, finite', 'inlet superficial velocity of a feed cannot be negative', 'physics'))
    if isinstance(num('jl'), float) and isinstance(num('jg'), float) and num('jl') + num('jg') <= 0:
        F.append(finding('INVALID_INPUT', 'jl+jg', 0.0, '> 0', 'no flow: nothing to simulate', 'physics'))
    if isinstance(num('tgas'), float) and not (250.0 <= num('tgas') <= 400.0):
        F.append(finding('INVALID_INPUT', 'Tgas', num('tgas'), '[250, 400] K', 'temperature outside the liquid-water range of the EOS data', 'physics'))
    if isinstance(num('eps'), float) and isinstance(num('d'), float) and not (0 <= num('eps') < num('d')):
        F.append(finding('INVALID_INPUT', 'eps', num('eps'), '[0, D)', 'roughness must be non-negative and smaller than D', 'physics'))
    for k in ('nodes', 'n_riser'):
        v = num(k)
        if v is not None and (not isinstance(v, float) or v < 3 or v != int(v)):
            F.append(finding('INVALID_INPUT', k, v, 'integer >= 3', 'mesh needs at least 3 cells', 'numerics'))
    if str(num('outlet_backflow', 'REFUSE')).upper() == 'RESERVOIR':
        a = num('outlet_reservoir_alpha', -1.0)
        if not isinstance(a, float) or not (0.0 < a < 1.0):
            F.append(finding('INVALID_INPUT', 'outlet_reservoir_alpha', a, '(0, 1)', 'RESERVOIR outlet needs the composition of the separator (no default)', 'module_config R22'))
    # ---------------- OUTSIDE_QUALIFIED_DOMAIN: the declared domain (data) ----------------
    for k, spec in dom.get('numeric', {}).items():
        v = num(k.lower())
        if v is None:
            if spec.get('required'):
                F.append(finding('OUTSIDE_QUALIFIED_DOMAIN', k, None, spec, 'parameter not given; the qualified value must be stated', spec.get('ref', '')))
            continue
        if not isinstance(v, float):
            F.append(finding('OUTSIDE_QUALIFIED_DOMAIN', k, v, spec, 'not a number', spec.get('ref', ''))); continue
        lo, hi = spec.get('min', -math.inf), spec.get('max', math.inf)
        if 'value' in spec:
            tol = spec.get('rel_tol', 1e-6) * abs(spec['value'])
            if abs(v - spec['value']) > tol:
                F.append(finding('OUTSIDE_QUALIFIED_DOMAIN', k, v, f"{spec['value']} (rel. tol. {spec.get('rel_tol', 1e-6)})", spec.get('why', 'not the qualified value'), spec.get('ref', '')))
        elif not (lo <= v <= hi):
            F.append(finding('OUTSIDE_QUALIFIED_DOMAIN', k, v, f'[{lo}, {hi}]', spec.get('why', 'outside the qualified range'), spec.get('ref', '')))
        if 'one_of' in spec and v not in spec['one_of']:
            F.append(finding('OUTSIDE_QUALIFIED_DOMAIN', k, v, spec['one_of'], spec.get('why', 'not a qualified value'), spec.get('ref', '')))
    for k, spec in dom.get('options', {}).items():
        v = num(k.lower(), spec.get('default'))
        vv = v.upper() if isinstance(v, str) else v
        allowed = [a.upper() if isinstance(a, str) else a for a in spec['one_of']]
        if vv not in allowed:
            F.append(finding('OUTSIDE_QUALIFIED_DOMAIN', k, v, spec['one_of'], spec.get('why', 'option not in the qualified set'), spec.get('ref', '')))
    for reg in dom.get('regions', []):
        # flow-rate region: list of boxes in (jl, jg); inside any box = qualified
        jl, jg = num('jl'), num('jg')
        if isinstance(jl, float) and isinstance(jg, float):
            inside = any(b['jl_min'] <= jl <= b.get('jl_max', math.inf) and b.get('jg_min', 0) <= jg <= b['jg_max'] for b in reg['boxes'])
            if not inside:
                F.append(finding('OUTSIDE_QUALIFIED_DOMAIN', 'jl,jg', [jl, jg], reg['boxes'], reg.get('why', ''), reg.get('ref', '')))
    return F

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('deck'); ap.add_argument('--domain', default=DEFAULT_DOMAIN)
    ap.add_argument('--mode', default='enforce', choices=['enforce', 'warn']); ap.add_argument('--json')
    a = ap.parse_args()
    deck = parse_namelist(open(a.deck).read())
    dom = json.load(open(a.domain))
    F = check(deck, dom)
    cats = {f['category'] for f in F}
    verdict = 'INVALID_INPUT' if 'INVALID_INPUT' in cats else ('OUTSIDE_QUALIFIED_DOMAIN' if cats else 'ACCEPT')
    rep = {'deck': a.deck, 'domain': dom.get('name'), 'domain_version': dom.get('version'), 'mode': a.mode, 'verdict': verdict, 'findings': F}
    if a.json:
        json.dump(rep, open(a.json, 'w'), indent=1)
    print(f"domain_guard: {verdict} ({len(F)} findings, domain {dom.get('name')} v{dom.get('version')})")
    for f in F:
        print(f"  {f['category']}: {f['parameter']} = {f['value']} not in {f['admissible']} -- {f['reason']} [{f['reference']}]")
    if verdict == 'INVALID_INPUT': return 2
    if verdict == 'OUTSIDE_QUALIFIED_DOMAIN' and a.mode == 'enforce': return 3
    return 0

if __name__ == '__main__':
    sys.exit(main())
