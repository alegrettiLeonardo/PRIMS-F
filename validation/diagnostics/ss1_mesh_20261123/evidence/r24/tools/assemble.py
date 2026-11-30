"""Assemble the R24 report from the parts (scratchpad r24/part_*.md). usage: assemble.py PARTS_DIR OUT.md"""
import re, sys, os

d, out = sys.argv[1], sys.argv[2]
rd = lambda n: open(os.path.join(d, n), encoding='utf-8').read().strip('\n')


def sections(text):
    """split on '### ' headings -> {number: block}"""
    res = {}
    for blk in re.split(r'(?m)^(?=### )', text):
        m = re.match(r'### (\d+\.\d+)', blk)
        if m:
            res[m.group(1)] = blk.strip('\n')
    return res


S = {}
for n in ('part_p0_p1rest.md', 'part_p02_p15.md', 'part_p03.md', 'part_p04.md', 'part_p11.md', 'part_p21.md',
          'part_p22_p25.md', 'part_p26.md', 'part_p26s.md', 'part_p27.md', 'part_p41.md', 'part_p43.md', 'part_p44.md'):
    S.update(sections(rd(n)))
pm1 = rd('part_pm1.md')
pm1 = pm1.replace('às 10:01 (relógio do WSL 07:0x) o teste de fumaça', 'às 07:01 o teste de fumaça')
pm1 = pm1.replace('(≈ 13 GB de CSV no total)', '(≈ 11 GB de CSV no total)')
pm1 = pm1.replace('### 1.4 Guarda de disco e memória (P−1.4) — ver resultado do teste', '### 1.4 Guarda de disco e memória (P−1.4) — PASS')
pm1 += """

Qualificação (`evidence/r24/operations/p14_test*.log`): instância de teste com estado próprio e queda **simulada** do
espaço (arquivo `fake_avail_mb`, 20 000 → 5 400 MB; o disco real não foi tocado). Teste 1: a retomada foi bit a bit,
mas o `pkill -f` do guarda casou com os próprios argumentos e o guarda se matou antes de gravar o STOP (defeito
corrigido: só processos cujo executável é um solver PRIMS-F são mortos). Teste 4 (versão final `guard24d.sh`): parada
preventiva, só o solver alvo morto (PID registrado no STOP), 3 corridas de produção intactas, guarda sobrevivente;
retomada pelo `restart_step6709.dat` atômico **bit a bit** contra a referência ininterrupta (monitor, conservation,
fields, boundary_conditions, junction_transmission, checkpoint). Política final: o guarda publica `MAXRUN` = 4 (sem
risco), 2 (orçamento negativo só pelo pagefile) ou 0 (nem a pior taxa observada cabe); todos os lançadores respeitam
`MAXRUN` sob a mesma trava.

Eventos reais durante a rodada (todos externos ao PRIMS-F: VHDX inalterado, memória do WSL inalterada, picos de carga
comprometida do Windows com extensão do pagefile; `RES/r24/incidents/`):

| Hora | Queda do C: | Pagefile | Ação do guarda |
|---|---|---|---|
| 08:33 | 23,1 → 17,5 GB em ≈ 3 min | 11,4 → 12,5 GB | PAUSE (sem lançamentos) → política graduada |
| 09:26 | 17,4 → 8,2 GB em ≈ 30 s | 12,5 → 18,9 GB | **parada preventiva** (3 corridas; retomadas por restart) |
| 11:29 | 20,9 → 13,2 GB em ≈ 30 s | 13,7 → 19,1 GB | teto 2 corridas; sem parada |
| 13:37 | 16,8 → 7,1 GB em ≈ 35 s | 17,5 → 23,7 GB | **parada preventiva** (2 corridas; relatadas como parciais); fila encerrada pela regra de risco |

Nenhuma exclusão, compactação, fstrim, diskpart, shutdown ou alteração do pagefile foi feita. Os arquivos de STOP foram
renomeados (registro preservado) para liberar a retomada.
"""
gates = rd('part_gates.md')
gates = gates.replace('| P2.6 DOE físico | **EXPLORATORY** | efeitos separador −26,5 s / −0,087 bar; alimentação +0,2 s; sensibilidade |',
                      '| P2.6 DOE físico | **EXPLORATORY** | efeitos separador −26,5 s / −0,087 bar, alimentação +0,2 s; sensibilidade: o sinal depende do controle de nível |')
gates = gates.replace('| P3.1 BDF2/MUSCL N51–N201 | **PASS** (BDF2/Roe N201); BDF2/MUSCL N201 ver adendo | sem pico de vazio |',
                      '| P3.1 BDF2/MUSCL N51–N201 | **PASS** | BDF2/Roe e BDF2/MUSCL + RESTART em N201 sem pico de vazio; MUSCL N101 → N201 +0,015 s |')
gates = gates.replace('| P3.5 convergência conjunta | **EXPLORATORY** | T∞ ≈ 78,5–79,0 s, sem GCI |',
                      '| P3.5 convergência conjunta | **EXPLORATORY** | T∞ ≈ 78,8 ± 0,1 s, sem GCI |')
gates = gates.replace('parada real às 09:26 bem-sucedida;', 'paradas reais às 09:26 e 13:37 bem-sucedidas;')
parts = [rd('part_head.md'), gates, pm1,
         '## 2. P0 — Consolidação da R23', S['2.1'], S['2.2'], S['2.3'], S['2.4'],
         '## 3. P1 — Robustez numérica', S['3.1'], S['3.2'], S['3.3'], S['3.4'], S['3.5'],
         '## 4. P2 — Dinâmica física dos contornos', S['4.1'], S['4.2'], S['4.3'], S['4.4'], S['4.5'], S['4.6'], S['4.7'],
         rd('part_p3.md'),
         '## 6. P4 — Fechamento e validação', S['6.1'], S['6.2'], S['6.3'], S['6.4'], S['6.5'],
         rd('part_p7.md'), rd('part_tail.md')]
txt = '\n\n'.join(parts) + '\n'
txt = txt.replace('(BBN 2010, p. 659: "the compression stabilizing effect can be also\nachieved through the closure of a choking valve at the top of the riser")',
                  '(BBN 2010, seção 8: "the compression stabilizing effect can be also achieved through the closure of a choking\nvalve at the top of the riser")')
txt = txt.replace('| 60 % | ≈ 47 % (inferido) | ≈ 13 |', '| 60 % | ≈ 47 % (inferido) | ≈ 11 (P_b de 3,07 a 2,67 bar entre −13 e −2 s) |')
old615 = 'Com o erro temporal controlado (diferença Δt 0,0625 → 0,03125 em N101 BDF2: ver adendo), as razões de diferenças em'
assert old615 in txt
txt = txt.replace(old615, 'Com o erro temporal estimado em N51 (BDF2 Δt 0,0625 → 0,015625: +0,06 s; a verificação em N101, corrida\n'
                  '`H2_F_N101_dt0.03125`, parou em 137 s na parada preventiva das 09:26 e não foi retomada), as razões de diferenças em')
old6 = ('guarda nova com teto de corridas graduado; dois novos surtos externos (−5,6 GB às 08:33 e\n'
        '   −9 GB às 09:26) tratados pelo guarda, o segundo com parada preventiva bem-sucedida.')
assert old6 in txt
txt = txt.replace(old6, 'guarda nova com teto de corridas graduado e teste de parada/retomada bit a bit; quatro surtos externos de\n'
                  '   carga comprometida do Windows (−5,6 GB às 08:33, −9 GB às 09:26, −7,7 GB às 11:29, −9,7 GB às 13:37) tratados\n'
                  '   pelo guarda, com duas paradas preventivas bem-sucedidas; a última encerrou a fila de lançamentos (τ_L = 5 s,\n'
                  '   retomada N101 Δt 0,03125 e N401 não executados).')
open(out, 'w', encoding='utf-8').write(txt)
print(out, len(txt), 'chars', txt.count('\n'), 'lines')
missing = [k for k in ('2.1', '2.2', '2.3', '2.4', '3.1', '3.2', '3.3', '3.4', '3.5', '4.1', '4.2', '4.3', '4.4', '4.5', '4.6', '4.7', '6.1', '6.2', '6.3', '6.4', '6.5') if k not in S]
print('missing sections:', missing)
