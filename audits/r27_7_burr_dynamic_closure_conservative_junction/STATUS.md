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
| G4 — simulações e cinco regimes | **EM EXECUÇÃO** (fila `q5`: V5_/C5_) | [FIVE_REGIME_QUALIFICATION](FIVE_REGIME_QUALIFICATION.md) |
| G5 — regressões | unit 49/49, pytest 150/150, diagnósticos 22/22 (solver real); regressão legada 8/8 **EM EXECUÇÃO** | [REGRESSION_REPORT](REGRESSION_REPORT.md) |
| G6 — publicação | pendente | — |

## Fila (uma execução pesada por vez)

`q5.sh`: JC_T3C05_H2M_B2 ✔ → JC_T3C11_330_B2 ✔ → JC_T3C05_IM_B3 → QR_c_* (8) → V5_T4C20_STABLE → V5_T3C17_OSC →
V5_T4C07_SS2 → V5_T3C11_SS3 → V5_T3C02_SS1 → C5_T4C20/T3C17/T4C07/T3C11.

## Decisões registradas

- Arquitetura B (traço + célula adjacente + frente); estratégia C não implementada (sem evidência de necessidade).
- Classificador dos cinco regimes congelado (hash `49f92667…`) antes de qualquer V5_/C5_.
- R27.6 corrigida: T3C11 estendida = um ciclo SS1 completo + um interrompido.
