"""Assembles the round-22 report: parts with @NAME@ placeholders + blocks '@@NAME' of the block files.
usage: assemble.py OUT.md PART.md [PART.md ...] -- BLOCKS.md [BLOCKS.md ...]"""
import re, sys

a = sys.argv[1:]
out = a[0]; i = a.index('--'); parts = a[1:i]; blockfiles = a[i + 1:]
blocks = {}
for bf in blockfiles:
    name = None
    for line in open(bf, encoding='utf-8'):
        if line.startswith('@@'):
            name = line[2:].strip(); blocks[name] = []
        elif name:
            blocks[name].append(line.rstrip('\n'))
ALIAS = {'EOS_AUDIT_TABLE': 'EOS_AUDIT', 'STEADY_TABLE': 'STEADY', 'EXIT_TABLE': 'EXIT', 'EIGEN_TABLE': 'EIGEN', 'STAGES_TABLE': 'STAGES',
         'PRESSURE_TABLE': 'PRESSURE', 'DOE_RUNS_TABLE': 'DOE_RUNS', 'DOE_EFFECTS_TABLE': 'DOE_EFFECTS', 'DOE_COND_TEXT': 'DOE_COND'}
text = '\n'.join(open(p, encoding='utf-8').read().rstrip('\n') + '\n' for p in parts)
missing = []


def sub(m):
    k = ALIAS.get(m.group(1), m.group(1))
    if k not in blocks:
        missing.append(m.group(1)); return m.group(0)
    return '\n'.join(blocks[k]).strip('\n')


text = re.sub(r'@([A-Z0-9_]+)@', sub, text)
open(out, 'w', encoding='utf-8').write(text)
print('written', out, len(text.splitlines()), 'lines; missing placeholders:', sorted(set(missing)))
