# R27.8 — P4: T4C07 (SS2 experimental), convergência espacial e temporal, SS2 independente

Experimento: SS2 (BBN 2010, Tabela 4; P_s = 2,69 bar, j_g0 = 0,30 m/s, j_l0 = 0,30 m/s). O classificador congelado
`r277_classify5.py` (`49f92667…`) é usado sem alteração. A incerteza de r = L_s/s_t e a definição de L_s estão em
[SS1_SS2_BOUNDARY_UNCERTAINTY](SS1_SS2_BOUNDARY_UNCERTAINTY.md).

## 1. Configuração congelada da R27.7 (P4.2, "inicialmente")

| corrida | malha / Δt_max | término | classificador congelado | T (s) | A (bar) | r (classif.) | r^BBN(1e-3) |
|---|---|---|---|---|---|---|---|
| V5_T4C07_SS2 (R27.7) | N51 / 0,0625 s | COMPLETED 900 s | **SS1** | 75,58 (σ 0,26) | 0,482 | 1,038 | 1,583 |
| C8_T4C07_N101 (R27.8, mesma configuração) | N101 / 0,0625 s | COMPLETED 900 s | **INDETERMINATE** (oscilação decaindo, p-p 0,046 bar) | 65,1 (σ 3,2) | 0,060 | — (sem bloqueio) | — |

**Convergência espacial da configuração R27.7: FAIL.** O regime muda entre N51 e N101. A causa foi identificada
([BURR_TD_FEEDBACK_ROOT_CAUSE](BURR_TD_FEEDBACK_ROOT_CAUSE.md) §4): em N101, o traço da junção entra em 53,5 s no
estado absorvente de deriva da variante BURR_TD e nunca mais volta ao estratificado (13 546 passos). Em N51 ele
alternou 40 vezes. A sensibilidade é a **qual passo** entra num estado absorvente criado pela variante, e não erro
de discretização da física. Por isso, N201 e os níveis de Δt da configuração R27.7 não foram executados: refinar um
artefato não mede convergência. A configuração R27.7 fica caracterizada como não convergente, e o caso é refeito
com a configuração final K_E, em que esse estado não existe (regra J3, base de vazões).

## 2. Configuração final K_R (`prims_f_r278_k`, q21)

A configuração final mudou duas vezes nesta etapa, ambas por correção causal de falhas de outros casos
(CRITICAL_FAILURES §3.7 e §3.8):

- K_E (`r278_g`) foi a configuração da q19/q19b;
- K_F = K_E + NATURAL;
- K_R = K_F + REFINE (`r278_k`), a final, rodada na q21.

Pela frente F, os níveis são refeitos com K_R e nada é combinado entre configurações.

### 2.1 Evidência K_E (`r278_g`, q19b; não combinada)

| corrida | malha / Δt_max | término | classificador | T (s) | A (bar) | r | r^BBN(1e-3) |
|---|---|---|---|---|---|---|---|
| KG_T4C07_N51 | N51 / 0,0625 s | COMPLETED 900 s | **SS1** | 82,54 (σ 0,031) | 0,491 | 1,077 (ciclos 1,076–1,080) | 1,586 (1,541–1,614) |
| KG_T4C07_N101 | N101 / 0,0625 s | cortada em 342,8 s pelo operador (q19b parada pela correção causal) | — | | | | |

Com K_E, T4C07 N51 é SS1 com r ≈ 1,08: o bloqueio passa da base do riser por cerca de 8 % de s_t. A diferença para o
experimental (SS2) está na fronteira r ≈ 1, não num regime qualitativamente diferente.

### 2.2 Configuração final K_R (q21 → q22)

Níveis fixados antes (q11 → q17 → q19 → q21, mesmos horizontes, 900 s):

| corrida | malha | Δt_max (s) | término | classificador | T (s) | A (bar) | r | r^BBN(1e-3) |
|---|---|---|---|---|---|---|---|---|
| KR_T4C07_N51 | N51 | 0,0625 | COMPLETED 900 s | **SS1** | 82,51 (σ 0,041) | 0,490 | 1,078 (1,077–1,079) | 1,581 (1,533–1,617) |
| KR_T4C07_N101 | N101 | 0,0625 | COMPLETED 900 s | **SS1** | 83,18 (σ 0,028) | 0,495 | 1,087 (1,085–1,088) | 1,625 (1,613–1,637) |
| KR_T4C07_N201 | N201 | 0,0625 | pendente | | | | | |
| KR_T4C07_N51_DT2 | N51 | 0,03125 | COMPLETED 900 s | **SS1** | 82,81 (σ 0,088) | 0,493 | 1,082 (1,082–1,083) | 1,596 (1,593–1,599) |
| KR_T4C07_N51_DT4 | N51 | 0,015625 | **FAIL** 9623 PREPARE_DISSIPATION em 674,10 s (NUMERICAL, ROOT_CAUSE_PARTIAL; CRITICAL_FAILURES §3.10) | — (fora da faixa pela regra) | | | | |

Grandezas de P4.2 a comparar entre os níveis, com ciclos alinhados pela mínima de P_b do classificador:

- L_s/s_t, período, pressão média, amplitude;
- inventários (M_l e M_g no tubo e no riser);
- penetração máxima da frente x_max e duração do bloqueio (t_blocked);
- fração de líquido do riser perdida no blowdown;
- fechamento de massa (`balance_l/g`);
- classificação.

O Δt efetivo vem de `steps.csv`: média e percentis do passo aceito e número de rejeições. Se os níveis Δt não
reduzirem o passo efetivo, o refinamento temporal é declarado ineficaz e não conta como evidência.

Passo efetivo medido (`steps.csv`):

| nível | passos aceitos | rejeições | Δt médio (s) | p5 / p50 / p95 (s) |
|---|---|---|---|---|
| N51 (0,0625) | 17 991 | 1 812 | 0,0500 | 0,027 / 0,054 / 0,0625 |
| N51_DT2 (0,03125) | 28 891 | 35 | 0,0312 | 0,03125 / 0,03125 / 0,03125 |
| N51_DT4 (0,015625) | 43 183 (até 674,10 s) | 15 | 0,0156 | 0,015625 / 0,015625 / 0,015625 |

O passo efetivo cai de fato (0,050 → 0,031 → 0,016 s), e o refinamento temporal é **efetivo**.

## 3. SS2 independente (P4.5)

Escolhido antes de simular (q12, mantido em q17/q19): **T4C03** (SS2 experimental; P_s = 2,69 bar, j_g0 = 0,50,
j_l0 = 0,32 m/s). Ele está mais longe de T4C07 no mapa. Na campanha R26 (fechamento fixo), T4C03 completou 1200 s
como SS2. Limitação histórica: aquela corrida usava a configuração R26, sem GAS_RESERVOIR na saída nem o perfil de
limite de gás.

- K_E (evidência, não combinada): KG_T4C03_N51 900 s COMPLETED → **SS2**. T 59,11 s (σ 0,05), A 0,567 bar, bloqueio
  em todo ciclo, r = 0,583 (8 ciclos, 0,582–0,586), r^BBN(1e-3) = 1,133 (1,127–1,136). Acerto pelo classificador
  congelado. Pelo diagnóstico secundário de BBN, a fronteira fica ambígua (SS1_SS2_BOUNDARY_UNCERTAINTY).
- K_R (q22): KR_T4C03_N51 900 s COMPLETED → **SS2**. T 59,11 s (σ 0,074), A 0,567 bar, bloqueio em todo ciclo, r = 0,584 (10 ciclos, 0,582–0,585), r^BBN(1e-3) = 1,131 (1,086–1,163 com ε de 1e-4 a 1e-2). **SS2 independente reproduzido** pelo classificador congelado. O diagnóstico secundário de BBN (r^BBN > 1) deixa a fronteira SS1–SS2 ambígua também neste caso.

## 4. Veredito P4

Pendente (q21). Campos do bloco de veredito: `T4C07_SPATIAL_CONVERGENCE`, `T4C07_TEMPORAL_CONVERGENCE`,
`SS1_SS2_BOUNDARY_RESOLUTION`, SS2 independente.
