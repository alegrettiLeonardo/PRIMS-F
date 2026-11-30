"""Assemble the R25 report from the parts in scratchpad r25. usage: assemble25.py PARTS_DIR OUT.md
Fails if a placeholder {{...}} is left or a section number is duplicated."""
import os, re, sys

d, out = sys.argv[1], sys.argv[2]
rd = lambda n: open(os.path.join(d, n), encoding='utf-8').read().strip('\n')
parts = [rd('part_head.md'), rd('part_pm1.md'), rd('part_p0.md'), rd('part_p1.md'),
         rd('part_p2impl.md') + '\n\n' + rd('part_p26.md'), rd('part_p3.md'),
         '## 6. P4 — Fechamento e validação física\n\n' + rd('part_p41.md') + '\n\n' + rd('part_p4rest.md'),
         rd('part_p7.md'), rd('part_gates.md'), rd('part_tail.md')]
text = '\n\n'.join(parts) + '\n'
left = re.findall(r'\{\{[A-Z0-9_]+\}\}', text)
if left:
    sys.exit('placeholders left: %s' % sorted(set(left)))
nums = re.findall(r'(?m)^###? (\d+(?:\.\d+)?)[. ]', text)
dup = sorted({n for n in nums if nums.count(n) > 1})
if dup:
    sys.exit('duplicated section numbers: %s' % dup)
open(out, 'w', encoding='utf-8', newline='\n').write(text)
print(out, len(text.splitlines()), 'lines; sections', ' '.join(nums))
