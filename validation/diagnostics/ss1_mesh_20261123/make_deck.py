#!/usr/bin/env python3
"""Derive a PRIMS-F deck from a base deck by explicit key=value overrides.

Usage: make_deck.py BASE.nml OUT.nml key=value [key=value ...]

Only the named keys change; every other line of the base deck is copied
verbatim. A key absent from the base deck is appended before the closing '/'.
String values must be given with their quotes (e.g. regime="'X'").
The list of overrides is echoed as a comment at the top of OUT.nml so the
deck documents its own provenance. Comment lines ('!') are never edited: a deck
derived from a derived deck carries the earlier overrides in its provenance
comment, and those must not absorb the new value (round-10 fix: before it, a
re-derived deck silently kept the base out_dir).
"""
import re
import sys


def main():
    base, out, *kv = sys.argv[1:]
    lines = open(base).read().split('\n')
    over = [a.split('=', 1) for a in kv]
    for k, v in over:
        pat = re.compile(r'(?<![A-Za-z0-9_])' + re.escape(k) + r'\s*=\s*(\'[^\']*\'|[^,\n/]*)')
        for j, line in enumerate(lines):
            if line.lstrip().startswith('!'):
                continue
            if pat.search(line):
                lines[j] = pat.sub(f'{k}={v}', line, count=1)
                break
        else:
            text = '\n'.join(lines)
            i = text.rstrip().rfind('/')
            lines = (text[:i] + f'  {k}={v}\n' + text[i:]).split('\n')
    text = '\n'.join(lines)
    hdr = '! derived from ' + base + ' with: ' + ' '.join(f'{k}={v}' for k, v in over) + '\n'
    open(out, 'w').write(hdr + text)


if __name__ == '__main__':
    main()
