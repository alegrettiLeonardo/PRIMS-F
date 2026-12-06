# R27.8 — Resumo executivo: seleção de regime a montante e qualificação dos cinco regimes

Modelo governante: drift-flux de Burr com inércia da mistura. Não há Two-Fluid nem calibração por caso. O classificador
`r277_classify5.py` ficou congelado (`49f92667…`). Branch `feature/r27-8-upstream-regime-five-regime-stability`,
empilhado sobre a R27.7 (`1109b26`, PR #9, Draft). Nenhum merge foi feito.

## 1. Resultado em uma frase

A rodada provou a causa do estado absorvente de BURR_TD e o substituiu por uma regra fundamentada: célula adjacente,
com a sonda de Burr pelas vazões. Também tornou contínua a curva acústica da junção (eventos FROZEN) e convergiu a
fronteira SS1–SS2 de T4C07. Com a configuração final única K_R, porém, o modelo acerta 2 dos 5 regimes
representativos (STABLE e SS1) e 1 de 3 independentes (SS2). OSC e SS3 param no limite de domínio do fechamento
estratificado na junção. **A qualificação dos cinco regimes FALHA, e as campanhas de 41/54 casos estão BLOQUEADAS.**

## 2. Configuração final K_R

`prims_f_r278_k` (`e9a54648…`, fontes `883eb37`). Todas as opções são opt-in; o padrão é bit a bit igual ao da R27.7
(LEGACY 8/8 IDENTICAL).

| bloco | opção | por quê |
|---|---|---|
| seleção de regime do traço | `junction_trace_regime='ADJACENT_CELL'` (J3) | o traço herda o regime da célula adjacente. Sem estado absorvente ([BURR_TD_FEEDBACK_ROOT_CAUSE](BURR_TD_FEEDBACK_ROOT_CAUSE.md)) |
| sonda de Burr | `burr_probe_basis='FLOW_RATES'` | a irreversibilidade de BURR_TD vinha da base de estado da sonda (Q2 PROVEN) |
| curva acústica da junção | `INTEGRAL`, M = 2, `junction_t1_curve_events='FROZEN'` | eventos de comutação constitutiva localizados, curva contínua (salto 1 em todo M) |
| recuperação | `junction_t1_frozen_recovery='NATURAL'`, `junction_t1_curve_step='REFINE'` | correções causais das paradas de T4C18 em 0,074 s e de T3C17 N101 (CRITICAL_FAILURES §3.7/§3.8) |

Configuração separada, **não final**: K_S = K_R + `junction_t1_event_locate='CONTRACT'` (`prims_f_r278_l`). É a
correção causal do 9623 numérico de T4C07 com Δt/4 (§3.10). Na corrida completa (q23b), KS_T4C07 com Δt_max 0,0625,
0,03125 e 0,015625 s **completa 900 s nos três níveis, sempre SS1**. O GCI temporal de r é 0,55 % (r = 1,079 / 1,082 /
1,084, extrapolado 1,089). As trajetórias K_S se separam das K_R na primeira contração de localização (t ≈ 37,8 s),
então K_S é outra trajetória e não um prolongamento de K_R. K_S não é combinada com K_R nem promovida.

## 3. Cinco regimes com K_R

| regime experimental | representativo | resultado | independente | resultado |
|---|---|---|---|---|
| STABLE | T4C20 | **STABLE** ✔ (N51; σ_∞ ≈ 0 dentro do GCI, margem não qualificada em malha) | — | não rodado |
| OSC | T3C17 | **FAIL** em 284 s (N51) / 260 s (N101, Δt/2): MODEL_DOMAIN_LIMIT, amplitude crescendo | T4C18 | SS2 ✘ |
| SS1 | T3C02 | **SS1** ✔ (T 79,5 contra 85,6 s; r 2,30) | — | — |
| SS2 | T4C07 | **SS1** ✘. Convergido: r = 1,094 extrapolado, GCI 0,38 %, faixa 1,087–1,095. O erro é de modelo | T4C03 | **SS2** ✔ |
| SS3 | T3C11 | **FAIL** em 97 s: MODEL_DOMAIN_LIMIT | T3C12 | INDETERMINATE (2 ciclos em 600 s; descritores de SS1) |

`FIVE_REGIME_AGREEMENT = 2/5`, `INDEPENDENT_CASE_AGREEMENT = 1/3`.

Conservação de massa ≤ 7,5e-12 relativo. Resíduo convergido da quantidade de movimento ≤ 3,8e-6 Pa. A sensibilidade
do classificador dá PASS (medição 36/36; limiar + janela 96,8 %).

## 4. O que foi provado, resolvido, evitado ou deixado em aberto

| item | classificação |
|---|---|
| realimentação de BURR_TD (fallback na reabertura + base de estado da sonda) | PROVEN |
| 9624 de T3C11 em 102 s (curva PIECEWISE) | ROOT_CAUSE_RESOLVED com INTEGRAL (R27.5), verificado desde t = 0 |
| 9623 de K8_T3C11 em 572 s (descontinuidade da curva INTEGRAL) | ROOT_CAUSE_RESOLVED com FROZEN no estado original |
| 9623 de T4C07 com Δt/4 em 674 s (localização do evento sem contração) | ROOT_CAUSE_PROVEN. Correção CONTRACT verificada no reprodutor e na corrida completa (KS_T4C07_N51_DT4 COMPLETED 900 s), fora de K_R |
| paradas de T3C11 (97 s), T3C17 (260–285 s) e das janelas de T3C05 (38 s) | MODEL_DOMAIN_LIMIT: o fechamento estratificado não tem raiz H4 na rarefação profunda da junção. Exige **decisão de modelagem do usuário** |
| 9621 / pressão de 0,095 bar (R27.6) | FAILURE_AVOIDED. A trajetória K_R nunca passa de 2,29 bar a; causa NOT_PROVEN |
| reestratificação | PARTIAL: mecanismo reversível, nunca exercitado em K_R (margem de Taitel–Dukler entre −53 e −5 m²/s² em todas as corridas) |
| T4C07: malha / tempo | K_R: PASS (espaço-tempo conjunto, Δt_eff ∝ Δx) / PARTIAL (DT4 FAIL). K_S, à parte: tempo 3/3 SS1, GCI 0,55 % |
| estabilidade linear (J_FULL) contra transiente (P8) | σ a 0,3–0,6 %, T a 0,01 %: PASS |

## 5. Bloqueios e próxima etapa recomendada

1. **Decisão de modelagem do usuário sobre o limite do fechamento estratificado na junção.** Ele bloqueia OSC e SS3,
   22/41 dos casos. As opções estão registradas em [QUALIFIED_DOMAIN](QUALIFIED_DOMAIN.md) §3:
   1. junção crítica/sônica;
   2. transição constitutiva no limite;
   3. extensão do domínio do fechamento.
2. **Modelo do comprimento de golfada.** T4C07 é SS1 numericamente resolvido contra SS2 experimental, com r^BBN ≈ 1,66.
3. Decidir se CONTRACT entra na configuração final. A q23b mostrou que ele completa o nível Δt/4 sem mudar a classe
   de T4C07; promovê-lo exige repetir os 5 + 3 casos com K_S, o que é decisão do usuário.
4. Otimização H4 (cache de curva, filtro NATURAL), com igualdade bit a bit. A face da junção consome 59–94 % da parede.

Depois de 1–3, repetir de uma só vez os cinco representativos e os três independentes com a configuração resultante,
antes de qualquer campanha.

Detalhes: [STATUS](STATUS.md), [QUALIFIED_DOMAIN](QUALIFIED_DOMAIN.md), [CAMPAIGN_READINESS](CAMPAIGN_READINESS.md),
[CRITICAL_FAILURES_9621_9623_9624](CRITICAL_FAILURES_9621_9623_9624.md).

## 6. Publicação

Draft PR **#10** https://github.com/alegrettiLeonardo/PRIMS-F/pull/10, empilhado sobre o PR #9 (base
`feature/r27-7-burr-dynamic-closure-conservative-junction`), sem merge. Detalhes em
[GITHUB_PUBLICATION_REPORT](GITHUB_PUBLICATION_REPORT.md).

## 7. Veredito

```text
GOVERNING_MODEL                  = BURR_DRIFT_FLUX
MIXTURE_INERTIA                  = PRESERVED
TWO_FLUID_MIGRATION              = NOT_PERFORMED
TARGET_REGIMES                   = STABLE,OSC,SS1,SS2,SS3

R276_BASELINE                    = FROZEN
R277_BASELINE                    = FROZEN
PR9_STATUS                       = DRAFT
STORAGE_CAPACITY                 = PASS
BACKUP_RESTORE                   = PASS
EXPERIMENTAL_UNIVERSE_41_54       = RECONCILED

BURR_TD_FEEDBACK_ROOT_CAUSE       = PROVEN
ADJACENT_CELL_SELECTION          = PARTIAL
CHARACTERISTIC_SELECTION         = PARTIAL
LIQUID_LEVEL_SELECTION           = PARTIAL
COUNTERCURRENT_APPLICABILITY     = PARTIAL
SELECTED_TRACE_REGIME_RULE       = ADJACENT_CELL + FLOW_RATES (J3)
RESTRATIFICATION                 = PARTIAL
INTER_REGIME_FLUX                = PARTIAL

ERROR_9623_ROOT_CAUSE             = PROVEN
ERROR_9623                       = UNRESOLVED
ERROR_9624                       = PARTIAL
ERROR_9621                       = PARTIAL
PRESSURE_ANOMALY_ROOT_CAUSE       = NOT_PROVEN
PRESSURE_ADMISSIBILITY            = PASS
SEALED_FACE_CRITERION            = PARTIAL

GLOBAL_JACOBIAN_QUAD             = PARTIAL
GLOBAL_STABILITY_ANALYSIS        = PARTIAL
MODAL_TRANSIENT_AGREEMENT         = PASS
UPSTREAM_CAPACITANCE_AUDIT        = PARTIAL
OSC_T3C17_ROOT_CAUSE             = SUPPORTED
OSC_SS3_PHYSICAL_DISTINCTION     = PARTIAL

T4C07_SPATIAL_CONVERGENCE         = PASS
T4C07_TEMPORAL_CONVERGENCE        = PARTIAL
T4C07_LS_ST_RATIO                = 1.091 (N201; Richardson 1.094)
T4C07_NUMERICAL_UNCERTAINTY       = GCI_fine 0.38 %, band 1.087-1.095
SS1_SS2_BOUNDARY_RESOLUTION       = RESOLVED
INDEPENDENT_SS2                  = PASS

T4C20_SIMULATED_REGIME            = STABLE
T3C17_SIMULATED_REGIME            = NONE (FAIL 284.33 s, MODEL_DOMAIN_LIMIT; pre-stop INDETERMINATE)
T3C02_SIMULATED_REGIME            = SS1
T4C07_SIMULATED_REGIME            = SS1
T3C11_SIMULATED_REGIME            = NONE (FAIL 97.02 s, MODEL_DOMAIN_LIMIT)
T3C12_SIMULATED_REGIME            = INDETERMINATE

STABLE_PHYSICAL_DEMONSTRATION    = PARTIAL
OSC_PHYSICAL_DEMONSTRATION       = FAIL
SS1_PHYSICAL_DEMONSTRATION       = PARTIAL
SS2_PHYSICAL_DEMONSTRATION       = PARTIAL
SS3_PHYSICAL_DEMONSTRATION       = FAIL

FIVE_REGIME_CLASSIFIER           = FROZEN
CLASSIFIER_SENSITIVITY           = PASS
FIVE_REGIME_AGREEMENT             = 2/5
INDEPENDENT_CASE_AGREEMENT        = 1/3
FIVE_REGIME_QUALIFICATION         = FAIL

MUSCL_GAS_POSITIVITY             = NOT_RUN
MUSCL_LIQUID_POSITIVITY          = NOT_RUN
BE_QUALIFICATION                 = PARTIAL
BDF2_QUALIFICATION               = FAIL
CRITICAL_WINDOWS_BE              = 0/2
CRITICAL_WINDOWS_BDF2            = 0/1
RESTART_QUALIFICATION            = PARTIAL (BE/K_R PASS bit a bit; BDF2 e MUSCL NOT_RUN)
MASS_CONSERVATION                = PASS
MOMENTUM_BALANCE                 = PASS

INTEGRAL_QUALIFICATION           = PARTIAL
MIXTURE_QUALIFICATION            = PARTIAL
H4_OPTIMIZATION                  = NOT_RUN
MEASURED_SPEEDUP                 = 1.40x N51 / 1.18x N101 (K_R vs K; FROZEN curve, not an optimisation)
N401_PERFORMANCE                 = PARTIAL

STRATEGY_C_NECESSITY             = NOT_PROVEN
LEGACY_REGRESSION_GATE           = PASS
NEW_VARIANT_QUALIFICATION        = FAIL
QUALIFIED_DOMAIN                 = PARTIAL

STABLE_READINESS                 = NOT_READY
OSC_READINESS                    = NOT_READY
SS1_READINESS                    = NOT_READY
SS2_READINESS                    = NOT_READY
SS3_READINESS                    = NOT_READY

CAMPAIGN_41_CASES                = BLOCKED
CAMPAIGN_54_CASES                = BLOCKED
CATENARY_V1_RC                   = NO_GO

PUSH                             = COMPLETED
R278_PULL_REQUEST                = CREATED
R278_PR_STATUS                   = DRAFT
R278_PR_BASE                     = feature/r27-7-burr-dynamic-closure-conservative-junction
R278_PR_URL                      = https://github.com/alegrettiLeonardo/PRIMS-F/pull/10
R278_CI_STATUS                   = PASS (Fortran 2018 operator verification, push 47621549972 e PR 47621595662)
MERGE                            = NOT_PERFORMED
```

READY significa aptidão para iniciar a campanha definitiva, não validação experimental concluída.
