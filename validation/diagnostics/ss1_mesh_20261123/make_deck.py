#!/usr/bin/env python3
"""Derive a PRIMS-F deck from a base deck by explicit key=value overrides.

Usage: make_deck.py BASE.nml OUT.nml key=value [key=value ...] [--manifest=OUT.json]

Only the named keys change; every other line of the base deck is copied
verbatim. A key absent from the base deck is appended before the closing '/'.
String values must be given with their quotes (e.g. regime="'X'").
The list of overrides is echoed as a comment at the top of OUT.nml so the
deck documents its own provenance.

Provenance rules (round 10/11):
- Comment lines ('!') are never edited. A deck derived from a derived deck carries the
  earlier overrides in its provenance comment; before round 10 the first match was inside
  that comment and the body silently kept the base out_dir/initial_u_file/time_dim.
- A Fortran namelist keeps the LAST assignment of a key, so every body assignment of an
  overridden key is replaced.
- After writing, the body is re-read and every override is checked against the effective
  (last) body value; a mismatch exits with status 3 and removes OUT.nml.
- --manifest writes JSON with the overrides, the effective body values and sha256 of the
  base deck, the derived deck and any file named by initial_u_file.
"""
import hashlib
import json
import os
import re
import sys


def _pattern(key):
    return re.compile(r'(?<![A-Za-z0-9_])' + re.escape(key) + r'\s*=\s*(\'[^\']*\'|"[^"]*"|[^,\n/!]*)', re.I)


def _is_comment(line):
    return line.lstrip().startswith('!')


def derive(text, overrides):
    lines = text.split('\n')
    for k, v in overrides:
        pat = _pattern(k)
        hit = False
        for j, line in enumerate(lines):
            if _is_comment(line):
                continue
            if pat.search(line):
                lines[j] = pat.sub(lambda m: f'{k}={v}', line)
                hit = True
        if not hit:
            body = '\n'.join(lines)
            i = body.rstrip().rfind('/')
            lines = (body[:i] + f'  {k}={v}\n' + body[i:]).split('\n')
    return '\n'.join(lines)


def body_values(text, key):
    """All assignments of key in the namelist body, in order (the last one is effective)."""
    pat = _pattern(key)
    vals = []
    for line in text.split('\n'):
        if _is_comment(line):
            continue
        vals += [m.group(1).strip() for m in pat.finditer(line)]
    return vals


def verify(text, overrides):
    bad = []
    for k, v in overrides:
        vals = body_values(text, k)
        if not vals or vals[-1] != v.strip():
            bad.append((k, v, vals))
    return bad


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


def main(argv):
    manifest = None
    args = []
    for a in argv:
        if a.startswith('--manifest='):
            manifest = a.split('=', 1)[1]
        else:
            args.append(a)
    base, out, *kv = args
    over = [a.split('=', 1) for a in kv]
    text = derive(open(base).read(), over)
    hdr = '! derived from ' + base + ' with: ' + ' '.join(f'{k}={v}' for k, v in over) + '\n'
    open(out, 'w').write(hdr + text)
    bad = verify(open(out).read(), over)
    if bad:
        os.remove(out)
        for k, v, vals in bad:
            sys.stderr.write(f'make_deck: override {k}={v} not effective in the body (body values: {vals})\n')
        sys.exit(3)
    if manifest:
        body = open(out).read()
        eff = {k: body_values(body, k)[-1] for k, _ in over}
        files = {'base': [base, sha256(base)], 'deck': [out, sha256(out)]}
        iu = body_values(body, 'initial_u_file')
        if iu:
            p = iu[-1].strip("'\"")
            files['initial_u_file'] = [p, sha256(p) if os.path.exists(p) else None]
        json.dump({'overrides': dict(over), 'effective_body': eff, 'files': files}, open(manifest, 'w'), indent=1)


if __name__ == '__main__':
    main(sys.argv[1:])
