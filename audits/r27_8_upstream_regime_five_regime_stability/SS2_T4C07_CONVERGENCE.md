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

## 2. Configuração final K_E (`prims_f_r278_g`, q19)

Níveis fixados antes (q11 → q17 → q19, mesmos horizontes, 900 s):

| corrida | malha | Δt_max (s) | término | classificador | T (s) | A (bar) | r | r^BBN(1e-3) |
|---|---|---|---|---|---|---|---|---|
| KG_T4C07_N51 | N51 | 0,0625 | pendente | | | | | |
| KG_T4C07_N101 | N101 | 0,0625 | pendente | | | | | |
| KG_T4C07_N201 | N201 | 0,0625 | pendente | | | | | |
| KG_T4C07_N51_DT2 | N51 | 0,03125 | pendente | | | | | |
| KG_T4C07_N51_DT4 | N51 | 0,015625 | pendente | | | | | |

Grandezas de P4.2 a comparar entre os níveis, com ciclos alinhados pela mínima de P_b do classificador:

- L_s/s_t, período, pressão média, amplitude;
- inventários (M_l e M_g no tubo e no riser);
- penetração máxima da frente x_max e duração do bloqueio (t_blocked);
- fração de líquido do riser perdida no blowdown;
- fechamento de massa (`balance_l/g`);
- classificação.

O Δt efetivo vem de `steps.csv`: média e percentis do passo aceito e número de rejeições. Se os níveis Δt não
reduzirem o passo efetivo, o refinamento temporal é declarado ineficaz e não conta como evidência.

## 3. SS2 independente (P4.5)

Escolhido antes de simular (q12, mantido em q17/q19): **T4C03** (SS2 experimental; P_s = 2,69 bar, j_g0 = 0,50,
j_l0 = 0,32 m/s). Ele está mais longe de T4C07 no mapa. Na campanha R26 (fechamento fixo), T4C03 completou 1200 s
como SS2. Limitação histórica: aquela corrida usava a configuração R26, sem GAS_RESERVOIR na saída nem o perfil de
limite de gás. Corrida K_E: KG_T4C03_N51 (900 s, q19), pendente.

## 4. Veredito P4

Pendente (q19). Campos do bloco de veredito: `T4C07_SPATIAL_CONVERGENCE`, `T4C07_TEMPORAL_CONVERGENCE`,
`SS1_SS2_BOUNDARY_RESOLUTION`, SS2 independente.
