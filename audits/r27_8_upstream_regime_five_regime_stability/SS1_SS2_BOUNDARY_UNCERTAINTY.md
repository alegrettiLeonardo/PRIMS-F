# R27.8 — P4.4: incerteza da fronteira SS1–SS2 (r = L_s/s_t)

O limiar físico r = 1 não é alterado e o classificador congelado `r277_classify5.py` (CRIT sha256 `49f92667…`) também
não. Tudo o que vem abaixo é informação **secundária**, relatada separadamente da classificação.

## 1. A definição computacional de L_s confere com a de BBN/Wordsworth?

**Não exatamente.** Baliño, Burr & Nemoto (2010, p. 656, conferido no PDF nesta rodada) calculam L_s integrando a
velocidade superficial do líquido no topo do riser **no período em que a fração de vazio [no topo] é zero**. Com isso
obtêm L_s = 33,4 m > s_t para o SS1 do caso 2, e citam Wordsworth et al. (1998) para o critério SS1 ⇔ L_s ≥ s_t.

O classificador congelado (R27.7) integra j_l no topo **durante o bloqueio da passagem de gás na base** (vazão de gás
na base ≤ 1e-4 × a média de entrada). As duas janelas diferem:

- a janela de BBN inclui a penetração da bolha: o gás já passou da base, mas a golfada ainda sai pelo topo. Nessa fase
  o líquido sai com a maior velocidade do ciclo;
- a janela do classificador exclui essa fase e inclui o tempo de bloqueio em que a coluna ainda não chegou ao topo,
  quando j_l no topo é pequeno ou nulo.

Assim, L_s do classificador é, na prática, um **limite inferior** de L_s de BBN. A documentação da R27.7
(`FIVE_REGIME_CLASSIFIER.md`, "integral de j_l no topo durante o bloqueio (BBN p. 656)") descreve a janela de modo
impreciso. A correção da documentação é registrada aqui. O classificador continua congelado: mudá-lo agora seria
alteração retrospectiva.

## 2. Diagnóstico secundário L_s^BBN (pré-registrado)

`evidence/r278/tools/r278_ls_bbn.py`: L_s^BBN(ε) = ∫ j_l,out·[α_out ≤ ε] dt, com os ciclos do próprio classificador
(função `analyse` importada sem alteração) e os últimos n_sig = 5 ciclos, como na decisão. α_out é a fração de vazio
da célula do topo (`monitor.csv`). Pré-registro (escrito antes da primeira execução): ε principal = 1e-3,
sensibilidade com ε = 1e-4 e 1e-2. Saída: `r278/classifier/LS_BBN_*.csv`.

| corrida | configuração | classificador congelado | r (classificador) | r^BBN(1e-3) | faixa de r^BBN (ε 1e-4…1e-2) |
|---|---|---|---|---|---|
| K8_T3C02 | K (J3 + INTEGRAL), N51 | SS1 | 2,303 | 2,362 | 2,279–2,462 |
| V5_T4C07_SS2 | R27.7 congelada, N51 | SS1 | **1,038** (1,036–1,042) | **1,583** | 1,531–1,612 |
| C5_T4C07_SS2 | controle R27.7, N51 | SS1 | 1,078 | 1,585 | 1,541–1,612 |

Para comparação, o modelo publicado de BBN dá L_s/s_t = 33,4/12,5463 = 2,66 para T3C02 (caso 2), a mesma ordem do
K8_T3C02.

**Consequência para T4C07.** Pela definição de BBN, a corrida N51 da R27.7 tem r ≈ 1,58 e fica longe da fronteira.
A proximidade r ≈ 1,04 relatada na R27.7 e no enunciado da R27.8 vem da janela do classificador, não da física
simulada. O SS1 simulado de T4C07 (experimental SS2) **não** se explica por incerteza numérica de r perto de 1:
pela definição de BBN, o modelo prevê uma golfada cerca de 58 % mais longa que o riser. A discrepância com o
experimento é de modelo (comprimento de golfada superestimado) ou da classificação experimental, e fica registrada
como tal.

## 3. Incerteza numérica de r com a configuração final K_E

A regra que governa é a pré-registrada antes de q12 em [CLASSIFIER_SENSITIVITY](CLASSIFIER_SENSITIVITY.md) §2.4,
sem alteração:

- r é a média dos 5 últimos ciclos, com o desvio-padrão entre ciclos;
- Richardson/GCI só se as três malhas convergirem monotonamente com 0 < R < 1;
- caso contrário, faixa = [mín., máx.] de r entre todos os níveis (malha e Δt) ± 2 desvios-padrão entre ciclos;
- se a faixa contiver 1, então `SS1_SS2_BOUNDARY_RESOLUTION = INCONCLUSIVE`.

Ela é aplicada às corridas da configuração final: KG_T4C07_N51, _N101, _N201, _N51_DT2 e _N51_DT4 (q19, binário
`prims_f_r278_g`, 900 s). Os nomes K8_* do §2.4 eram os da candidata K, antes da correção causal. Os níveis e o
horizonte são os mesmos.

Acréscimos de 2026-12-03 22:40, antes de qualquer resultado KG_T4C07:

1. A mesma regra é aplicada, separadamente e como diagnóstico, a r^BBN(1e-3).
2. Uma corrida que não completa vira `FAIL` no seu nível e não entra na faixa.

Resultados: §4, preenchida após a q19.

Acréscimo de 2026-12-04, antes de qualquer resultado KR_. A configuração final passou de K_E para K_R por correção
causal de falhas de **outros** casos (CRITICAL_FAILURES §3.7 e §3.8). A regra acima é aplicada às corridas
KR_T4C07_N51, _N101, _N201, _N51_DT2 e _N51_DT4 (q21, `prims_f_r278_k`), com os mesmos níveis e horizonte. Valores de
K_E não entram na faixa de K_R.

## 4. Resultados

### 4.1 K_E (evidência, não combinada)

Só o nível N51 completou: KG_T4C07_N51, r = 1,077 (ciclos 1,076–1,080), r^BBN(1e-3) = 1,586. KG_T4C07_N101 foi cortada
em 342,8 s pela troca de configuração. A regra exige todos os níveis, então não há faixa de K_E.

### 4.2 K_R

Os níveis rodaram na q22 com `prims_f_r278_k`, 900 s cada. Dos cinco níveis, quatro completam e todos dão SS1. N51_DT4
é FAIL em 674,10 s (9623, numérico; CRITICAL_FAILURES §3.10) e fica fora da faixa pelo acréscimo 2.

| nível | r (5 últimos ciclos, σ) | r^BBN(1e-3) (σ) |
|---|---|---|
| N51 | 1,0778 (0,0009) | 1,5808 (0,0029) |
| N101 | 1,0869 (0,0007) | 1,6249 (0,0043) |
| N201 | 1,0909 (0,0010) | 1,6437 (0,0032) |
| N51_DT2 | 1,0823 (0,0004) | 1,5960 (0,0026) |
| N51_DT4 | FAIL | FAIL |

As três malhas convergem monotonicamente (R = 0,451 para r e 0,425 para r^BBN), então vale Richardson/GCI:

- r: p = 1,15, valor extrapolado 1,0943, GCI_fino 0,38 %, faixa **1,0868–1,0951**;
- r^BBN(1e-3): p = 1,23, valor extrapolado 1,6576, GCI_fino 1,05 %, faixa 1,6264–1,6610;
- como verificação, a faixa conservadora [mín., máx.] ± 2σ sobre os quatro níveis completos dá 1,0759–1,0929 para r e
  1,5750–1,6500 para r^BBN.

Nenhuma faixa contém 1, então **`SS1_SS2_BOUNDARY_RESOLUTION = RESOLVED`**: K_R prevê SS1 para T4C07 de forma
numericamente resolvida. O erro de regime contra o experimental SS2 é de modelo (§2), e não de incerteza numérica
perto de r = 1. A convergência temporal é PARTIAL, porque DT4 falha. Detalhes em
[SS2_T4C07_CONVERGENCE](SS2_T4C07_CONVERGENCE.md) §4.
