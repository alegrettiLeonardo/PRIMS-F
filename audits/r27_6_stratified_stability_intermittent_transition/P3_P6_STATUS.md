# R27.6 — Status consolidado P3–P6

(Consolida `GLOBAL_QUAD_JACOBIAN.md`, `MIXTURE_SCALING_QUALIFICATION.md`, `ERROR_9624_ROOT_CAUSE.md`,
`MUSCL_GAS_POSITIVITY.md`, `JUNCTION_OPTIMIZATION.md`, `N401_PERFORMANCE.md`, `CONVERGENCE_STUDY.md`,
`QUALIFIED_DOMAIN.md`, `CAMPAIGN_READINESS.md`. Prioridade da rodada: P1/P2 e a correção da causa provada; itens
abaixo com NOT_RUN são declarados como tal, sem aprovação implícita.)

## P3 — Numérica

| item | resultado | status |
|---|---|---|
| curva INTEGRAL RK4, M = 1…16 | 4ª ordem no trecho suave (T3C11); não monótona sem localização de trocas (T3C05) — `INTEGRAL_RK4_CONVERGENCE.md` | PASS / SUPPORTED |
| Jacobianos em quádrupla precisão (global) | não refeito; a análise de sinal de Δ foi feita em 40 dígitos na ferramenta independente (Δ ~ 1e13–1e20 nos estados aceitos) | NOT_RUN (substituído) |
| escala MIXTURE do H7R | sem novas corridas; resultado R27.5 (falhas 167 → 4) mantido | NOT_RUN (sem mudança) |
| erro 9624 (T3C05/BDF2 44,703 s) | causa: `prepare_dissipation` (8000) + face da junção sem convergência (1624) com a curva `PIECEWISE`; testes `K_T3C05_H2M_IN` (INTEGRAL) e `M_T3C05_H2M` (MONOTONE) — ver `CRITICAL_WINDOWS_BE_BDF2.csv` | ver CSV |
| positividade do gás com MUSCL | janelas críticas usam `spatial_reconstruction='NONE'`; não reavaliado | NOT_RUN |
| janelas críticas BE/BDF2 | `CRITICAL_WINDOWS_BE_BDF2.csv` | ver CSV |

## P4 — Desempenho

| item | ANTES | DEPOIS | SPEEDUP | RSS | CPU/S FÍSICO | ERRO | REGRESSÃO |
|---|---|---|---|---|---|---|---|
| N401 | — | — | — | — | — | — | NOT_RUN (não priorizado; nenhuma otimização implementada) |
| T3C11 janela 102,3→130 s (N51, BE) | LINEAR 250 s parede (≈ 9,0 s/s físico) | MONOTONE 961 s (≈ 34,8 s/s) | 0,26 (MONOTONE mais lenta) | — | ver ANTES/DEPOIS | — | padrões bit a bit |

`JUNCTION_OPTIMIZATION`: nenhuma alteração de desempenho nesta rodada (NOT_RUN).

## P5 — Simulações

| caso | experimento (BBN 2010) | R27.6 | status |
|---|---|---|---|
| T3C02 | SS1 | regressão R27.4/R27.5: 900 s idênticos bit a bit (SS1 PASS herdado: T 79,48 s) | PASS (padrão) |
| T3C11 | SS3 | janela a partir do reinício R27.4 (≈ 102,3 s): LINEAR (binário final R27.5 e R27.6) e MONOTONE completam 130 s; base do riser bloqueada e pressão crescente (formação de golfada); a "parada em 102,404 s" da R27.5 era de corridas interrompidas com binários intermediários (REFUTADA) — continuação até 330 s abaixo | ver abaixo |
| T3C11 / T3C12 desde t = 0 | SS3 / SS3 | não executados (prioridade dada às janelas críticas; LINEAR ≈ 9 s de parede por s físico) | NOT_RUN |
| T3C05 | SS1 | janela FA_T3C05: para em 41,084 s (padrão e MONOTONE) — necessidade de fechamento intermitente na junção demonstrada | FAIL (bloqueio físico identificado) |
| SS2 (T4C06, T4C05), SS3 (T4C01) desde t = 0 | — | não executados | NOT_RUN |

Comparação tabular: `SS1_SS2_SS3_COMPARISON.csv`.

### D_T3C11_330 (padrão) e E2_T3C11_330 (MONOTONE)

(preenchido ao fim da corrida)

## P6 — Convergência, domínio, campanha

| item | status |
|---|---|
| estudo de convergência (malha/tempo) com MONOTONE | NOT_RUN |
| regressões | `REGRESSION_REPORT.md` |
| domínio qualificado | inalterado (Catenary V1.0 RESEARCH_ONLY, R26); `MONOTONE` e `BARNEA1991` são opt-in experimentais/diagnósticos, **não** promovidos |
| prontidão da campanha de 41 casos | **NOT_READY** (T3C05 bloqueado na junção; T3C11 sem transiente completo desde t = 0; SS2/SS3 não demonstrados). Plano: (1) fechamento intermitente na junção com o critério físico; (2) T3C11/T3C05 desde t = 0 com MONOTONE; (3) só então os 41 casos. Campanha **não iniciada**. |
