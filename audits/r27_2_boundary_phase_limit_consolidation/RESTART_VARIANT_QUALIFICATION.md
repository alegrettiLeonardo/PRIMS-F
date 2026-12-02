# R27.2 — Restart com variantes e com mudança constitutiva

`RESTART_VARIANTS = PASS`. Commit `abdea30`; testes `r272/rst272.sh`, `rst272b.sh` (`evidence/regression/rst272.log`),
fixture T4C05 (R26, Euler implícito, formato 3), configuração V6 + SHI_PROFILE + LIQUID_RESERVOIR.

## Contrato

- Corrida com variante ou extensão ativa grava o formato 4 = formato 3 + registro de todas as chaves da relação de deriva.
  A família legada continua gravando o formato 3, byte a byte.
- Ao ler: relação do arquivo ≠ relação da corrida (ou arquivo sem registro lido por uma variante) ⇒ recusa, a menos que
  `restart_closure_change='REPLAY'`.
- `REPLAY`: as variáveis conservativas são preservadas (a transformação é admissível: mesma EOS, mesmas massas e
  quantidade de movimento); as velocidades de partida (sementes da recuperação) são descartadas e recuperadas com a nova
  relação; o histórico BDF2 é descartado (primeiro passo Euler implícito); a corrida é marcada no `run_status.txt`
  (`restart_closure_change=REPLAY (replay with constitutive change)`) e no contrato. Não é uma trajetória física contínua.

## Resultados

| teste | resultado |
|---|---|
| A. mesma relação, formato 4, Euler implícito, reinício no passo 3656 (t = 200,13 s), sem chave | **PASS**: 9 saídas e o checkpoint final idênticos bit a bit |
| B1. fixture BBN (formato 3) lido pela variante sem `REPLAY` | **PASS**: recusado ("generated with another riser closure … set restart_closure_change=REPLAY") |
| B2. arquivo formato 4 da variante lido por SHI2005 sem `REPLAY` | **PASS**: recusado |
| B3. o mesmo com `REPLAY` | **PASS**: aceito, mensagem e marcação presentes |
| B4. fixture formato 3 lido pela família legada, sem chave | **PASS**: aceito (compatibilidade) |
| C1. BDF2 com `REPLAY` a partir do fixture de Euler | **PASS**: conclui; 1 136 passos BDF2 e 166 de Euler (reinícios do histórico) |
| C2. BDF2, mesma relação, formato 4, reinício no passo 3497 | **PASS**: monitor, campos, junção e checkpoint idênticos bit a bit |
| D. `GAS_RESERVOIR` sem limite gasoso | **PASS**: recusado na partida |

Consequência para a R27.1: a ablação da R27.1 reiniciou variantes a partir de estados BBN sem declarar; com o binário da
R27.2 essas corridas exigem `REPLAY` e passam a recuperar as sementes com a nova relação — por isso não são reproduzidas
bit a bit (diferença esperada, não regressão). A ablação da R27.2 declara `REPLAY` em todas as partidas de variante.
