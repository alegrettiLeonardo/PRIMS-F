#!/usr/bin/env python3
"""Round 13 P0.4: mandatory preflight and JSON manifest of a PRIMS-F run.

Nothing is run. The deck is derived (make_deck rules), the SOLVER is asked what it reads
(PRIMS_PARSE_ONLY_OUT) and the intended values are compared with the effective ones. Any
divergence, duplicated field, missing input or overwrite risk aborts with a non-zero status
and leaves no deck and no PASS manifest behind.

Usage:
  preflight.py --bin BIN --base BASE.nml --id RUN_ID --runs-dir DIR --decks-dir DIR
               [--note TEXT] key=value [key=value ...]
  preflight.py --verify MANIFEST.json        (right before launch: hashes and out_dir again)

Exit status: 0 PASS; 2 usage; 4 overwrite risk; 5 duplicated field in the base body;
6 intended != effective (or solver did not echo a requested key); 7 missing/invalid input;
8 verification of an existing manifest failed.

The manifest (DECKS/RUN_ID.manifest.json) holds: run id and unique id, Git SHA and working
tree state, binary hash, compiler, BLAS/LAPACK and environment, hashes of the deck, of its
base and of every input file, every parameter as read by the solver, mesh / time step /
tolerances / options, initial state, perturbation and checkpoint settings, and the exclusive
output directory.
"""
import datetime
import hashlib
import json
import os
import platform
import re
import socket
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_deck  # noqa: E402

SUMMARY_KEYS = ['nodes', 'n_riser', 'time_dim', 'dt_max_s', 'dt_start_s', 'dt_min_s', 'tol_res', 'newton_max',
                'output_interval_s', 'field_interval_s', 'checkpoint_interval_s', 'closure_pipe', 'closure_riser',
                'flux_scheme', 'use_muscl', 'dissipation_mode', 'newton_jacobian', 'newton_globalization',
                'jac_dissipation_fd', 'junction_model', 'junction_transmission', 'junction_seal',
                'junction_seal_jacobian', 'junction_seal_ijac_u2', 'junction_t1_acoustic_curve',
                'junction_t1_acoustic_substeps', 'chexal_derivative', 'u1_storage', 'time_scheme',
                'momentum_ledger', 'initial_u_file', 'perturbation_amplitude']
FILE_KEYS = ['initial_u_file', 'initial_u_prev_file']


class Abort(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status
        self.message = message


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


def norm(v):
    """Canonical form of one namelist value (string, logical, number)."""
    v = str(v).strip().strip(',').strip()
    if v[:1] in "'\"":
        return v.strip("'\"").rstrip()
    if v.upper() in ('.TRUE.', 'T', '.T.'):
        return 'T'
    if v.upper() in ('.FALSE.', 'F', '.F.'):
        return 'F'
    try:
        return repr(float(v.replace('d', 'e').replace('D', 'e')))
    except ValueError:
        return v.upper()


def body_assignments(text):
    """Every 'key = value' of the namelist body, in order; comments and quoted text ignored."""
    out = []
    for line in text.split('\n'):
        if line.lstrip().startswith('!'):
            continue
        code = line.split('!', 1)[0] if "'" not in line and '"' not in line else line
        masked = re.sub(r"'[^']*'|\"[^\"]*\"", lambda m: 'Q' * len(m.group(0)), code)
        for m in re.finditer(r'(?<![A-Za-z0-9_])([A-Za-z_][A-Za-z0-9_]*)\s*=', masked):
            key = m.group(1).lower()
            vals = make_deck.body_values(code, m.group(1))
            out.append((key, vals[-1] if vals else ''))
    return out


def duplicated_fields(text):
    seen, dup = {}, {}
    for k, v in body_assignments(text):
        if k in seen:
            dup.setdefault(k, [seen[k]]).append(v)
        seen[k] = v
    return dup


def effective_namelist(binary, deck):
    with tempfile.TemporaryDirectory() as d:
        out = os.path.join(d, 'eff.nml')
        subprocess.run([binary, deck], env=dict(os.environ, PRIMS_PARSE_ONLY_OUT=out), cwd=d,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if not os.path.exists(out):
            return None
        eff = {}
        for line in open(out, errors='replace'):
            m = re.match(r'\s*([A-Za-z0-9_]+)\s*=(.*?)\s*,?\s*$', line)
            if m:
                eff[m.group(1).lower()] = m.group(2).strip()
        return eff


def run(cmd, cwd=None):
    try:
        return subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                              universal_newlines=True, timeout=60).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ''


def git_info(repo):
    if not run(['git', 'rev-parse', '--git-dir'], repo):
        return {'available': False}
    dirty = [l for l in run(['git', 'status', '--porcelain', '--', 'scr', 'Makefile'], repo).split('\n') if l.strip()]
    diff = run(['git', 'diff', 'HEAD', '--', 'scr', 'Makefile'], repo)
    return {'available': True, 'sha': run(['git', 'rev-parse', 'HEAD'], repo),
            'branch': run(['git', 'rev-parse', '--abbrev-ref', 'HEAD'], repo),
            'source_dirty': bool(dirty), 'source_dirty_files': dirty,
            'source_diff_sha256': hashlib.sha256(diff.encode()).hexdigest() if dirty else None}


def toolchain(binary):
    comment = run(['readelf', '-p', '.comment', binary])
    compilers = sorted(set(re.findall(r'GCC: \([^)]*\) [0-9.]+', comment)))
    libs = {}
    for line in run(['ldd', binary]).split('\n'):
        m = re.match(r'\s*(\S+) => (\S+)', line)
        if m and re.search(r'blas|lapack|gfortran|gomp', m.group(1)):
            libs[m.group(1)] = os.path.realpath(m.group(2))
    return {'compiler_in_binary': compilers, 'gfortran_on_path': run(['gfortran', '--version']).split('\n')[0],
            'linked_libraries': libs}


def environment():
    keys = ['OMP_NUM_THREADS', 'OPENBLAS_NUM_THREADS', 'MKL_NUM_THREADS']
    return {'hostname': socket.gethostname(), 'platform': platform.platform(), 'cpu_count': os.cpu_count(),
            'python': platform.python_version(), 'threads_env': {k: os.environ.get(k) for k in keys},
            'prims_env': {k: v for k, v in os.environ.items() if k.startswith('PRIMS_')}}


def input_files(eff):
    files = {}
    for k in FILE_KEYS:
        p = norm(eff.get(k, ''))
        if not p:
            continue
        if not os.path.isfile(p):
            raise Abort(7, f'{k} does not exist: {p}')
        rec = {'path': p, 'sha256': sha256(p), 'lines': sum(1 for l in open(p, errors='replace') if l.strip())}
        side = os.path.splitext(p)[0] + '.json'
        if os.path.isfile(side):
            try:
                js = json.load(open(side))
                rec['sidecar'] = {'path': side, 'sha256': sha256(side),
                                  'content': {a: b for a, b in js.items() if not isinstance(b, (list, dict)) and len(str(b)) < 400}}
            except ValueError:
                rec['sidecar'] = {'path': side, 'sha256': sha256(side), 'content': None}
        files[k] = rec
    return files


def preflight(binary, base, run_id, runs_dir, decks_dir, overrides, note=''):
    if not re.fullmatch(r'[A-Za-z0-9_.+-]+', run_id):
        raise Abort(2, 'run id must match [A-Za-z0-9_.+-]+')
    for p, what in ((binary, 'binary'), (base, 'base deck')):
        if not os.path.isfile(p):
            raise Abort(7, f'{what} not found: {p}')
    out_dir = os.path.join(os.path.abspath(runs_dir), run_id)
    deck = os.path.join(os.path.abspath(decks_dir), run_id + '.nml')
    manifest = os.path.join(os.path.abspath(decks_dir), run_id + '.manifest.json')
    for p in (out_dir, deck, manifest):
        if os.path.lexists(p):
            raise Abort(4, f'overwrite risk: {p} already exists')
    over = [(k, v) for k, v in overrides]
    keys = [k.lower() for k, _ in over]
    if len(set(keys)) != len(keys):
        raise Abort(5, 'override given more than once: ' + ', '.join(sorted(k for k in set(keys) if keys.count(k) > 1)))
    for forced in ('out_dir', 'regime'):
        if forced in keys:
            raise Abort(2, f'{forced} is set by the preflight (exclusive output directory); do not pass it')
    over += [('regime', f"'{run_id}'"), ('out_dir', f"'{out_dir}'")]
    base_text = open(base).read()
    dup = duplicated_fields(base_text)
    if dup:
        raise Abort(5, 'duplicated fields in the base deck body: ' + '; '.join(f'{k}: {v}' for k, v in sorted(dup.items())))
    text = make_deck.derive(base_text, over)
    hdr = '! derived from ' + base + ' with: ' + ' '.join(f'{k}={v}' for k, v in over) + '\n'
    text = hdr + text
    bad = make_deck.verify(text, over)
    dup = duplicated_fields(text)
    if bad or dup:
        raise Abort(6 if bad else 5, f'derived deck body inconsistent: lost {bad}; duplicated {dup}')
    os.makedirs(os.path.dirname(deck), exist_ok=True)
    with open(deck, 'x') as f:
        f.write(text)
    try:
        eff = effective_namelist(binary, deck)
        if eff is None:
            raise Abort(6, 'the solver did not write its effective namelist (PRIMS_PARSE_ONLY_OUT)')
        diverged = []
        for k, v in over:
            if k.lower() not in eff:
                diverged.append({'key': k, 'intended': v, 'effective': None})
            elif norm(eff[k.lower()]) != norm(v):
                diverged.append({'key': k, 'intended': v, 'effective': eff[k.lower()]})
        body_mismatch = []
        for k, v in body_assignments(text):
            if k in eff and norm(eff[k]) != norm(v) and ',' not in eff[k] and ',' not in v.strip().rstrip(','):
                body_mismatch.append({'key': k, 'deck': v, 'effective': eff[k]})
        if diverged or body_mismatch:
            raise Abort(6, 'intended != effective: ' + json.dumps(diverged + body_mismatch))
        files = input_files(eff)
        now = datetime.datetime.now(datetime.timezone.utc)
        bsha, dsha = sha256(binary), sha256(deck)
        man = {
            'manifest_version': 1, 'verdict': 'PASS', 'run_id': run_id,
            'run_uid': f'{run_id}-{now.strftime("%Y%m%dT%H%M%SZ")}-{dsha[:8]}-{bsha[:8]}',
            'created_utc': now.isoformat(), 'note': note,
            'git': git_info(os.path.abspath(os.path.join(HERE, '..', '..', '..'))),
            'binary': {'path': os.path.abspath(binary), 'sha256': bsha, 'size': os.path.getsize(binary)},
            'toolchain': toolchain(binary), 'environment': environment(),
            'deck': {'path': deck, 'sha256': dsha, 'base': os.path.abspath(base), 'base_sha256': sha256(base)},
            'inputs': files,
            'intended': {k: v for k, v in over},
            'summary': {k: norm(eff[k]) for k in SUMMARY_KEYS if k in eff},
            'initial_state': {'initial_u_file': files.get('initial_u_file'),
                              'perturbation_amplitude': norm(eff['perturbation_amplitude']) if 'perturbation_amplitude' in eff else None,
                              'restart_history_file': files.get('initial_u_prev_file')},
            'checkpoint': {'checkpoint_interval_s': norm(eff['checkpoint_interval_s']) if 'checkpoint_interval_s' in eff else None,
                           'file': os.path.join(out_dir, 'checkpoint.dat')},
            'out_dir': out_dir,
            'effective': {k: eff[k] for k in sorted(eff)},
        }
        with open(manifest, 'x') as f:
            json.dump(man, f, indent=1)
        return man, manifest
    except BaseException:
        if os.path.exists(deck):
            os.remove(deck)
        raise


def verify(manifest):
    man = json.load(open(manifest))
    bad = []
    if man.get('verdict') != 'PASS':
        bad.append('verdict is not PASS')
    for what, rec in (('binary', man['binary']), ('deck', man['deck'])):
        if not os.path.isfile(rec['path']) or sha256(rec['path']) != rec['sha256']:
            bad.append(f'{what} changed or missing: {rec["path"]}')
    for k, rec in man.get('inputs', {}).items():
        if not os.path.isfile(rec['path']) or sha256(rec['path']) != rec['sha256']:
            bad.append(f'input {k} changed or missing: {rec["path"]}')
    if os.path.lexists(man['out_dir']):
        bad.append(f'out_dir already exists: {man["out_dir"]}')
    if bad:
        raise Abort(8, '; '.join(bad))
    return man


def main(argv):
    try:
        if argv[:1] == ['--verify']:
            man = verify(argv[1])
            print(f'preflight verify PASS {man["run_uid"]}')
            return 0
        opt, kv, i = {}, [], 0
        while i < len(argv):
            if argv[i] in ('--bin', '--base', '--id', '--runs-dir', '--decks-dir', '--note'):
                opt[argv[i][2:]] = argv[i + 1]
                i += 2
            else:
                if '=' not in argv[i]:
                    raise Abort(2, f'not key=value: {argv[i]}')
                kv.append(tuple(argv[i].split('=', 1)))
                i += 1
        for need in ('bin', 'base', 'id', 'runs-dir', 'decks-dir'):
            if need not in opt:
                raise Abort(2, f'missing --{need}\n' + __doc__)
        man, path = preflight(opt['bin'], opt['base'], opt['id'], opt['runs-dir'], opt['decks-dir'], kv, opt.get('note', ''))
        print(f'preflight PASS {man["run_uid"]} manifest {path}')
        return 0
    except Abort as e:
        sys.stderr.write(f'preflight ABORT ({e.status}): {e.message}\n')
        return e.status


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
