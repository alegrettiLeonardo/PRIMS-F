# R27.8 — Seleção característica do regime no traço da junção (`junction_trace_regime='CHARACTERISTIC'`)

## 1. Formulação

O padrão de escoamento de uma célula é transportado com a onda cinemática (de vazão), não com o sinal de j nem com a
velocidade de uma fase. No traço do lado do oleoduto, com o fechamento k que o traço usa:

1. A = ∂F/∂U do traço (`point_state` com k); espectro por `dgeev_3x3`.
2. Espectro real com λ₂ > 0 (onda cinemática entrando na junção vinda do oleoduto): o traço toma o regime da célula
   adjacente do oleoduto (regra `ADJACENT_CELL`).
3. λ₂ ≤ 0, ou espectro não real: o padrão é definido na própria junção, e o traço usa a sua decisão pela base de
   vazões (`FLOW_RATES`, Taitel–Dukler no equilíbrio estratificado das vazões do traço).

O último λ₂ avaliado fica em `jt_char_last` e em `regime_flow_rates.csv` (`trace_lambda2`, `trace_own`,
`trace_adjacent`).

## 2. Implementação e limitação encontrada

`CHARACTERISTIC` ativa `jtr_on` (o mesmo mecanismo de BURR_TD) e, com ele, **herda a nova tentativa da R27.7**:
quando o passo é rejeitado, ele é refeito uma vez com o outro fechamento do traço. O resultado só é aceito se a
sonda no estado convergido confirmar esse fechamento. Se ela não confirmar e as atualizações do passo já tiverem se
esgotado, o passo é aceito como "inconsistente". Esse caminho é independente da seleção característica.

## 3. Resultados (ablação, [JUNCTION_SELECTION_ABLATION.csv](JUNCTION_SELECTION_ABLATION.csv))

| caso | J4 (CHARACTERISTIC + FLOW_RATES) | comparação |
|---|---|---|
| T3C02 | SS1, 79,49 s, 0,208 bar, 900 s; 0 mudanças de traço pela regra característica; 75 novas tentativas; 1 passo inconsistente | **bit a bit igual a J5** (BURR_TD + FLOW_RATES): a seleção característica não mudou nenhuma decisão |
| T3C11 | 9623 em 101,677 s; 6 mudanças do traço; 15 novas tentativas; 0 inconsistentes | para **antes** do controle (102,165 s) e de J5 (102,244 s) |

## 4. Conclusão

- Em T3C02 a seleção característica é inócua.
- Em T3C11 ela atua (6 trocas), mas não remove a parada da junção perto de 102 s, que tem outra causa
  (curva acústica linearizada por partes da junção, R27.5).
- A herança da nova tentativa com troca constitutiva contraria a exigência da rodada ("sem troca constitutiva
  arbitrária para aceitar o passo"). **J4 não é escolhida como candidata.**

`CHARACTERISTIC_SELECTION = IMPLEMENTED / NOT_SELECTED`. Para uso futuro, a separação entre a seleção característica
e a nova tentativa exigiria uma opção própria. Não foi feita porque os resultados não indicaram ganho.
