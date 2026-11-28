#!/usr/bin/env python3
"""R26: assemble the report and the two V1 documents from the parts (scratchpad), fill the remaining placeholders,
and refuse to write if any '{{' placeholder is left. usage: assemble26.py PARTS_DIR DOCS_DIR EVID_SIZE"""
import io, re, sys, os
P, DOCS, EVID = sys.argv[1:4]
rd = lambda n: io.open(os.path.join(P, n), encoding='utf-8').read().rstrip('\n') + '\n'


def nl_table():
    t = rd('nl_table.md')
    out = []
    for l in t.splitlines():
        if l.startswith('| T'):
            c = l.split('|')
            c[4] = re.sub(r'(\d)\.(\d)', r'\1,\2', c[4])                       # T_exp / T_BBN with decimal comma
            if c[1].strip() == 'T3C20': c[5] = ' +3,3·10⁻⁵ '
            if c[1].strip() == 'T4C15': c[5] = ' −1,1·10⁻⁴ '
            c[5] = c[5].replace('-0,', '−0,')
            if c[1].strip() == 'T3C17': c[6] = ' **INDETERMINATE** (parado por custo aos 25,8 s) '
            if c[1].strip() in ('T4C08', 'T4C11'): c[6] = ' não executado (duplicado da R24) '
            l = '|'.join(c)
        out.append(l)
    return '\n'.join(out) + '\n'


summary = rd('summary0.md').replace('{{REG_SHORT}}', rd('reg_short.md').strip())
head = rd('part_head.md').replace('{{SUMMARY}}', summary)
p4 = rd('part_p4.md').replace('{{P4_NL_TABLE}}', nl_table()).replace('{{P4_NL_TEXT}}', rd('part_p4_nltext.md'))
p4 = p4.replace('{{P46_M2M}}', '12 ciclos estabelecidos: período a −3,9 … +3,4 % do BBN (média 2,0 %), ΔP_b a −7 … +8 %; regime igual ao da coluna s_min em 9/12')
p4 = p4.replace('{{P46_M2M_STATUS}}', 'PASS')
p4 = p4.replace('{{P46_EXP}}', 'estável × instável 17/19 e tipo exato 9/19')
gates = rd('part_gates.md').replace('{{G_REG}}', rd('reg_gate.md').strip())
tail = rd('part_tail.md').replace('{{EVID_SIZE}}', EVID)
report = '\n'.join([head, rd('part_pm1.md'), rd('part_p0.md'), rd('part_p1.md'), rd('part_p16.md'), rd('part_p2a.md'),
                    rd('part_p2b.md'), rd('part_p2c.md'), rd('part_p3.md'), p4, rd('part_p5.md'), rd('part_p6.md'),
                    rd('part_reg.md'), '## 10. Matriz de gates\n\n' + gates, tail])
matrix = rd('MATRIX_draft.md').replace('{{GATES}}', gates)
domain = rd('DOMAIN_draft.md')
for name, txt in (('PRIMSF_R26_CATENARY_CONSTITUTIVE_NUMERICAL_STABILITY_QUALIFICATION.md', report),
                  ('PRIMSF_CATENARY_V1_QUALIFICATION_MATRIX.md', matrix), ('PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md', domain)):
    left = [l for l in txt.splitlines() if '{{' in l]
    if left:
        print('PLACEHOLDERS LEFT in', name, left[:5]); sys.exit(1)
    io.open(os.path.join(DOCS, name), 'w', encoding='utf-8', newline='\n').write(txt)
    print(name, len(txt.splitlines()), 'lines')
