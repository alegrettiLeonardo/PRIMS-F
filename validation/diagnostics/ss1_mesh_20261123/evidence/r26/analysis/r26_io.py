#!/usr/bin/env python3
"""R26 reader for PRIMS-F run outputs: transparent .csv / .csv.gz access and an equivalence test.

open_text(run_dir, name) -> text stream of NAME (prefers NAME, else NAME.gz)
read_table(run_dir, name) -> (header list, numpy float array); Fortran 3-digit exponents without 'E' are parsed
equivalence(run_dir) -> checks every COMPACTION.tsv entry: sha256 of the decompressed stream == recorded original
Usage: r26_io.py check RUN_DIR      (exit 1 on any mismatch)
"""
import gzip, hashlib, io, os, re, sys

_EXP3 = re.compile(r'(?<=\d)([+-]\d{3})$')


def open_text(run_dir, name):
    p = os.path.join(run_dir, name)
    if os.path.exists(p):
        return open(p, 'r', encoding='ascii', errors='replace')
    if os.path.exists(p + '.gz'):
        return io.TextIOWrapper(gzip.open(p + '.gz', 'rb'), encoding='ascii', errors='replace')
    raise FileNotFoundError(p)


def num(s):
    s = s.strip()
    try:
        return float(s)
    except ValueError:
        if _EXP3.search(s):
            return float(_EXP3.sub(r'E\1', s))
        return float('nan')


def read_table(run_dir, name, usecols=None):
    import numpy as np
    with open_text(run_dir, name) as f:
        head = f.readline().strip().split(',')
        rows = []
        for line in f:
            parts = line.rstrip('\n').split(',')
            if usecols is not None:
                parts = [parts[i] for i in usecols if i < len(parts)]
            rows.append([num(x) for x in parts])
    if usecols is not None:
        head = [head[i] for i in usecols]
    n = max((len(r) for r in rows), default=0)
    arr = np.full((len(rows), n), np.nan)
    for i, r in enumerate(rows):
        arr[i, :len(r)] = r
    return head, arr


def equivalence(run_dir):
    m = os.path.join(run_dir, 'COMPACTION.tsv')
    bad = []
    if not os.path.exists(m):
        return bad, 0
    lines = open(m).read().splitlines()[1:]
    for ln in lines:
        name, nbytes, sha, _, _ = ln.split('\t')
        h = hashlib.sha256(); size = 0
        with gzip.open(os.path.join(run_dir, name + '.gz'), 'rb') as g:
            for chunk in iter(lambda: g.read(1 << 20), b''):
                h.update(chunk); size += len(chunk)
        if h.hexdigest() != sha or size != int(nbytes):
            bad.append(name)
    return bad, len(lines)


if __name__ == '__main__':
    if len(sys.argv) == 3 and sys.argv[1] == 'check':
        bad, n = equivalence(sys.argv[2])
        print(f"{n} compacted files, {len(bad)} mismatches {bad}")
        sys.exit(1 if bad else 0)
    print(__doc__)
