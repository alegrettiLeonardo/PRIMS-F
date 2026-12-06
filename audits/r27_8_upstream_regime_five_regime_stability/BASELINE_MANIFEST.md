# R27.8 — Manifesto das baselines congeladas (P0)

As três baselines pedidas estão congeladas por hash SHA-256 de binário, deck e saídas principais em
[BASELINE_RUNS_SHA256.csv](BASELINE_RUNS_SHA256.csv) (24 corridas; gerado por
`evidence/r278/tools/r278_baseline_manifest.py`). Nenhuma delas foi reexecutada por cima. As corridas da R27.8 usam
prefixos novos (`C8_`, `D8_`, `J*_`, `L8_`, `P8_`, `F8_`, `QA_`) em `r278/runs/`.

| Baseline | Significado | Corridas | Binário |
|---|---|---|---|
| `R276_FIXED_STRATIFIED` | controle: oleoduto estratificado fixo (`pipe_regime_mode='FIXED_STRATIFIED'`), conjunto de opções Z da R27.4 | QR_c_* (regressão 8/8, inclusive T3C02 legado 900 s) e C5_* (T3C11, T3C17, T4C07, T4C20) | `prims_f_r277_c` `1b2d23d8…` |
| `R277_DYNAMIC_BURR_SUBCELL` | DYNAMIC_BURR + SUBCELL sem sonda do traço (fixtures F_D111) | F_D111_T3C05_IM_B2/B3 (9623 em 41,08 s, preservado como evidência) | idem |
| `R277_BURR_TD_TRACE` | variante R27.7 (DYNAMIC_BURR + `junction_trace_regime='BURR_TD'`) | V5_* (5 regimes), V5X_T3C17_OSC_600, JC_* (janelas críticas) | idem |

Classificador dos cinco regimes: `r277_classify5.py`, hash do dicionário de critérios
`49f92667d70eec3e798cdae419a96c71c0b236939d585954e4e829d70fe422b3`, inalterado. Nenhum limiar foi modificado na R27.8.

Código: a R27.8 parte de `1109b26` (cabeça do PR #9). O padrão de todas as opções novas reproduz a R27.7: com
`burr_probe_basis='STATE'` e `junction_trace_regime='OFF'|'BURR_TD'` o caminho executado é o mesmo. Verificação dinâmica:
`D8_T3C02_J1_DIAG` (binário `prims_f_r278_a`, deck V5) reproduz `V5_T3C02_SS1` linha a linha no `monitor.csv` até
399,9 s; `J3_T3C02` (FLOW_RATES + ADJACENT_CELL) é bit a bit igual a `QR_c_T3C02_H` (legado) em 900 s, porque nenhuma
célula é instável pelas suas vazões nesse caso. A regressão 8/8 completa com o binário final está em
[REGRESSION_REPORT](REGRESSION_REPORT.md).

Universo experimental: [EXPERIMENTAL_UNIVERSE_41_54.csv](EXPERIMENTAL_UNIVERSE_41_54.csv), com 54 casos (7 STABLE,
20 OSC, 9 SS1, 5 SS2, 13 SS3) e 41 prioritários (Tabelas 3–4: 5 STABLE, 13 OSC, 9 SS1, 5 SS2, 9 SS3). A diferença 54 − 41
são os 13 casos da Tabela 5 (P_s ≈ 4,1 bar a), fora da campanha prioritária da R26 (`case_matrix.json`, Tabelas 3–4).
Tabela 3: 21 casos; Tabela 4: 20. Nenhuma campanha completa foi executada.
