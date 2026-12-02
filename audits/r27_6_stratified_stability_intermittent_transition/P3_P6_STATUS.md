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
| T3C11 | SS3 | janela a partir do reinício R27.4 (≈ 102,3 s): LINEAR (binário final R27.5 e R27.6) e MONOTONE completam 130 s; base do riser bloqueada e pressão crescente (formação de golfada); a "parada em 102,404 s" da R27.5 era de corridas interrompidas com binários intermediários (REFUTADA). Continuação (`D_T3C11_330`): **dois ciclos SS1** (intervalo 78,21 s) até 258,570 s (9621, refluxo na junção) | **regime divergente** (SS1 simulado × SS3 experimental) |
| T3C11 / T3C12 desde t = 0 | SS3 / SS3 | não executados (prioridade dada às janelas críticas; LINEAR ≈ 9 s de parede por s físico) | NOT_RUN |
| T3C05 | SS1 | janela FA_T3C05: para em 41,084 s (padrão e MONOTONE) — necessidade de fechamento intermitente na junção demonstrada | FAIL (bloqueio físico identificado) |
| SS2 (T4C06, T4C05), SS3 (T4C01) desde t = 0 | — | não executados | NOT_RUN |

Comparação tabular: `SS1_SS2_SS3_COMPARISON.csv`.

### D_T3C11_330 (padrão) e E2_T3C11_330 (MONOTONE)

`D_T3C11_330`: mesmo reinício R27.4 (≈ 102,3 s), fechamento padrão (LINEAR) + diagnóstico `BARNEA1991`, binário
`prims_f_r276_k` (485ac47), BE, `time_dim = 330`. Terminou em **258,570 s com status 9621**
(`termination_reason=PREPARE_DISSIPATION`, última rejeição 2073), após 4 478 passos aceitos, 120 rejeitados e 1 835 s
de parede. Balanço de massa: máximo |resíduo| 5,9e-12 kg (líquido) e 1,4e-12 kg (gás). Fases detectadas por
`r276_cycle_phases.py` (limiares de detecção sobre saídas; o mesmo detector reproduz em T3C02 os períodos de
79,40–79,53 s, contra 79,48 s da R27.4; arquivo `evidence/T3C02_cycle_phases_check.txt`):

| ciclo | base bloqueada (α_rb < 1e-3) | líquido no topo (α_out < 0,01) | penetração do gás (α_rb > 0,1) | pico do blowout | j_l pico / j_g | p_rb máx. | classe |
|---|---|---|---|---|---|---|---|
| 1 | 105,08 s | 144,72 s | 164,47 s | 174,82 s | 1,36 / 2,11 m/s | 2,996 bar | SS1 |
| 2 | 184,00 s | 223,26 s | 242,68 s | 253,05 s | 1,39 / 2,07 m/s | 2,996 bar | SS1 (aberto: a corrida para na queda do líquido) |

Intervalo entre penetrações: **78,21 s**. Cada ciclo tem as quatro fases de Taitel (1986): formação da golfada
(≈ 40 s, p_rb 2,26 → 2,99 bar), produção com o riser cheio (≈ 20 s, j_l ≈ 0,43 m/s), penetração do gás e blowout
(j_l até 2,5 m/s, j_g até 2,3 m/s) e queda do líquido. Evidência: `evidence/D_T3C11_330/` (status, eventos de domínio,
`monitor.csv.gz`), `evidence/D_T3C11_330_cycle_phases.txt`, figura `plots/T3C11_window_extended_default.png`.

**Comparação com o experimento.** T3C11 é **SS3** em BBN 2010 (sem bloqueio da base). A simulação produz **SS1**
(bloqueio completo e líquido no topo antes da penetração), em dois ciclos consecutivos e iguais. Com o fechamento
padrão, o modelo **superestima a severidade** neste ponto de operação. Ressalvas: a janela parte do estado R27.4
em 102,3 s, não de t = 0; não houve estudo de malha nem de passo; e a fronteira SS1/SS3 depende da capacidade a
montante e da separação, sobre as quais não há dados (R24/R25). **SS3 não está demonstrado.** A divergência de regime
é uma constatação física desta rodada, e nenhum parâmetro foi ajustado para eliminá-la.

**Causa da parada em 258,570 s.** Ela ocorre no fim do 2º blowout, quando o líquido cai de volta e a base do riser
reabre (α_rb 0,006 → 0,11). Os eventos de domínio do último passo são `FR_TRANSITION` (Fr_j = 2,92 > 2,3),
`JUNCTION_REFLUX_MARGIN` (j_trace = −1,12 m/s, `MODEL_LIMITATION`) e `ALPHA_CRITICAL`. No mesmo ponto do ciclo 1
(180,297 s) houve um passo aceito com dt = 3,7 ms e p_rb = 1,31 bar (abaixo do separador), e p_rb voltou a 2,27 bar
em 0,1 s. É um transiente acústico de um passo na junção, não uma fase do ciclo. No ciclo 2, o último passo aceito
(4 478, dt = 1,56 ms) já tem p_rb = 0,095 bar, um estado **não físico**, e o passo seguinte falha em
`prepare_dissipation`. A reabertura da base produz, nos dois ciclos, uma rarefação espúria na junção: na primeira vez
ela se recupera, na segunda não. O bloqueio é o da **família A
da R26** (refluxo intenso na junção com Fr_j elevado). Não se trata de perda de hiperbolicidade do estratificado:
os 80 601 candidatos de junção com espectro complexo são 80 543 de classe 1 (fora do domínio estratificado, IKH ≤ 0
ou X_TD ≥ 1), 0 na faixa de u_i e 58 sem margens calculáveis. Isso confirma, por outra via, a necessidade do
fechamento intermitente na junção.

`E2_T3C11_330` (MONOTONE): **NOT_RUN**. A fila foi interrompida pelo operador depois do lançamento de `D`, porque
MONOTONE custa 3,8× nesta janela e não mudou o desfecho de nenhuma janela crítica (H7). A comparação a 330 s fica para
a próxima sessão, se o usuário decidir promover a lei.

## P6 — Convergência, domínio, campanha

| item | status |
|---|---|
| estudo de convergência (malha/tempo) com MONOTONE | NOT_RUN |
| regressões | `REGRESSION_REPORT.md` |
| domínio qualificado | inalterado (Catenary V1.0 RESEARCH_ONLY, R26); `MONOTONE` e `BARNEA1991` são opt-in experimentais/diagnósticos, **não** promovidos |
| prontidão da campanha de 41 casos | **NOT_READY** (T3C05 bloqueado na junção; T3C11 sem transiente completo desde t = 0; SS2/SS3 não demonstrados). Plano: (1) fechamento intermitente na junção com o critério físico; (2) T3C11/T3C05 desde t = 0 com MONOTONE; (3) só então os 41 casos. Campanha **não iniciada**. |
