# R27.3 — Arquitetura de frente única × extensões

## Arquitetura atual

Uma frente rastreada no oleoduto (`front_cell`, reconstrução sub-célula, remapeamento conservativo) separa o estado
estratificado a montante de uma região **monofásica líquida** (`CLOSURE_LIQUID`, `U₂ ≡ 0`) até a junção; uma frente de
penetração no riser (`head_cell`). A junção escolhe entre H4 (gás transmitido), configurações seladas e, desde esta
rodada, H4R.

## Onde a frente única deixa de bastar (necessidade demonstrada)

| situação | evidência | o que falta |
|---|---|---|
| Gás do riser entra no oleoduto com este selado (`u_g(U_M) < 0`, estado esquerdo líquido) | T4C01, T3C11, T3C08, T3C06: paradas 3621/9621 removidas por H4R | resolvido **na célula da frente**; células líquidas entre a frente e a junção ainda não recebem gás |
| Ponte líquida formando-se contra oleoduto estratificado com `u_g(U_M) < 0` | T3C05, t = 40,879 s (`JUNCTION_LAMBDA2_NONPOSITIVE.md` §5) | região de golfada **bifásica** atrás da frente |

## Estratégias

| | descrição | custo | conservação | decisão |
|---|---|---|---|---|
| A | manter frente única e região líquida; face da junção resolve H4R só onde o estado esquerdo pode receber gás | implementado (`79a4ca6`) | fluxo único por face | **adotada** como passo mínimo; cobre 4 das 5 janelas de junção |
| B | várias frentes rastreadas no oleoduto (frente da golfada + frente de bolhas) | reescrita do rastreamento, remapeamento e do Jacobiano de frente | conservativa se cada frente tiver remapeamento próprio | **não justificada** pela evidência atual |
| C | células de golfada com fechamento próprio (`BENDIKSEN_MIRROR`) entre a frente e a junção: `U₂ ≥ 0` nessas células, frente passa a separar estratificado de golfada aerada (Rankine–Hugoniot com `U₂* ≠ 0`) | `cell_closure` por célula, RH da frente com três fluxos, configuração H7R na junção | conservativa (mesmos fluxos de face; RH completa na frente) | **extensão mínima necessária** para T3C05; não implementada nesta rodada |

Justificativa de C sobre B: o gás que entra pela junção não forma uma segunda descontinuidade que precise ser
rastreada — ele é transportado pela onda cinemática do fechamento espelhado dentro da golfada, que o esquema de Roe
resolve como nas células do riser. O que muda é só a natureza do estado atrás da frente.

## Requisitos de C (para a próxima rodada)

1. `cell_closure(i)` = espelhado para `front_cell < i ≤` junção quando `U₂(i) > 0` ou a face da junção transmite gás.
2. Frente: três condições de salto com `U₂*` livre; velocidade `s` deixa de ser a do contato de gás.
3. Junção: configuração H7R (frente + transmissão reversa), 6 × 6, com teste de Lax na frente.
4. Qualificação: fixture T3C05 (estado de `r273/runs/X_T3C05_GFR/restart.dat`), teste unitário da configuração, balanço
   de gás no oleoduto, e as dez janelas sem regressão.

## Veredito

`SINGLE_FRONT_ARCHITECTURE = INSUFFICIENT` — demonstrado por T3C05 (janela) e T3C11 (desde t = 0, 102 s): a região
atrás da frente precisa poder ser bifásica. Com a estratégia A cobre 9/10 janelas.
`ARCHITECTURE_EXTENSION = PARTIAL` (estratégia A implementada e qualificada; estratégia C especificada, não implementada).
