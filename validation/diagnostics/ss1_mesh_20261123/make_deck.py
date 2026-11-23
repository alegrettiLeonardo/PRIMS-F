#!/usr/bin/env python3
"""Derive a PRIMS-F deck from a base deck by explicit key=value overrides.

Usage: make_deck.py BASE.nml OUT.nml key=value [key=value ...]

Only the named keys change; every other line of the base deck is copied
verbatim. A key absent from the base deck is appended before the closing '/'.
String values must be given with their quotes (e.g. regime="'X'").
The list of overrides is echoed as a comment at the top of OUT.nml so the
deck documents its own provenance.
"""
import re
import sys


def main():
    base, out, *kv = sys.argv[1:]
    text = open(base).read()
    over = [a.split('=', 1) for a in kv]
    for k, v in over:
        pat = re.compile(r'(?<![A-Za-z0-9_])' + re.escape(k) + r'\s*=\s*(\'[^\']*\'|[^,\n/]*)')
        if pat.search(text):
            text, n = pat.subn(f'{k}={v}', text, count=1)
        else:
            i = text.rstrip().rfind('/')
            text = text[:i] + f'  {k}={v}\n' + text[i:]
    hdr = '! derived from ' + base + ' with: ' + ' '.join(f'{k}={v}' for k, v in over) + '\n'
    open(out, 'w').write(hdr + text)


if __name__ == '__main__':
    main()
