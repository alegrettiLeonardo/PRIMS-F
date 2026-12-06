# R27.7 — STATUS (memória persistente da rodada)

Branch `feature/r27-7-burr-dynamic-closure-conservative-junction` a partir de `c60ed5d` (tag
`R276_BURR_STRATIFIED_STABILITY_BASELINE`). Binário final `prims_f_r277_c` (sha256 `1b2d23d8…`), fontes do
commit `6b17a6c`. Resultados fora do repositório: `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r277/`.

| Gate | Estado | Evidência |
|---|---|---|
| G0 — PR #8, CI, pull, baseline, recursos, benchmarks dos 5 regimes | **PASS** | [R276_BASELINE_MANIFEST](R276_BASELINE_MANIFEST.md) |
| G1 — auditoria de Burr, critério, contracorrente, Bhagwat, seleção | **PASS** (sem repetir R16/R27.6; seleção Bendiksen) | [BURR_MODEL_COMPLIANCE](BURR_MODEL_COMPLIANCE.md) |
| G2 — DYNAMIC_BURR + SUBCELL, junção, fixtures | **PASS** (implementado; correção do defeito da nova tentativa no binário c) | [DYNAMIC_BURR_SUBCELL_DERIVATION_IMPLEMENTATION](DYNAMIC_BURR_SUBCELL_DERIVATION_IMPLEMENTATION.md) |
| G3 — 9623/9624/9621, anomalia T3C11, face selada, Jacobiano quad | **PARCIAL**: 9624 e 9621 resolvidos nas janelas, 9623 contornado (PARTIAL), quad NOT_RUN | [CRITICAL_FAILURES](CRITICAL_FAILURES_9623_9624_9621_T3C11.md) |
| G4 — simulações e cinco regimes | **FAIL físico** (variante 1/5: STABLE ✔; SS1→STABLE, SS2→SS1, SS3 decai, OSC→SS2); T3C11 completa desde t = 0 | [FIVE_REGIME_QUALIFICATION](FIVE_REGIME_QUALIFICATION.md) |
| G5 — regressões | **PASS**: legado 8/8 bit a bit, unit 49/49, pytest 150/150, diagnósticos 22/22 | [REGRESSION_REPORT](REGRESSION_REPORT.md) |
| G6 — publicação | Draft PR #9 (https://github.com/alegrettiLeonardo/PRIMS-F/pull/9), HEAD final `1109b26`, CI PASS em `1109b26` (execuções 47005988538 e 47005984294; antes, também em `a618e56`); sem merge | [EXECUTIVE_SUMMARY](EXECUTIVE_SUMMARY.md) |

## Filas executadas (uma execução pesada por vez)

`q1`–`q2` (binários a/b: fixtures F_D111 e J; o defeito de J levou ao binário c) → `q4`/`q5` (c: JC_T3C05_IM_B2,
JC_T3C05_H2M_B2, JC_T3C11_330_B2, JC_T3C05_IM_B3, QR_c_* 8/8) → `q5`/`q6`/`q7` (V5_T4C20, V5_T4C07, V5_T3C11, V5_T3C02,
V5_T3C17 a 300 s + extensão V5X a 600 s, C5_T4C07, C5_T3C11, C5_T4C20, C5_T3C17). Cada substituição de fila foi feita
matando o processo pai e criando uma fila nova: um script em execução nunca é editado.

## Decisões registradas

- Arquitetura B (traço + célula adjacente + frente); estratégia C não implementada (sem evidência de necessidade).
- Classificador dos cinco regimes congelado (hash `49f92667…`) antes de qualquer V5_/C5_.
- R27.6 corrigida: T3C11 estendida = um ciclo SS1 completo + um interrompido.
