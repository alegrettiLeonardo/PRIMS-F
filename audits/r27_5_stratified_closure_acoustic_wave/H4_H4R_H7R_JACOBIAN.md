# R27.5 — Jacobianos das faces H4, H4R, H7R; λ₂ = 0; MUSCL do gás

(Consolida `H4_H4R_H7R_JACOBIAN`, `LAMBDA2_TRANSITION_QUALIFICATION` e `MUSCL_GAS_POSITIVITY`.)

## 1. Jacobianos das faces

| face | forma | mudança nesta rodada | verificação |
|---|---|---|---|
| H4 / H7 | teorema da função implícita com os mapas elementares (`t1s_side`) derivados por diferenças (`t1s_col`, estênceis de recurso) | com `INTEGRAL`, o mapa do lado do oleoduto é a curva integral (as diferenças atravessam a curva verdadeira, contínua) | erro ~1e-4 relativo herdado (R27.3, real128); não refeito |
| H4R / H7R | diferenças centrais da solução completa | **estênceis de recurso** (`face_fd_col`): unilateral de segunda ordem do lado resolúvel; h/4 e 4h. Motivo: status 73 em T3C11 a 102,169 s (amostra `U₁ − h` sem solução H4R) | só com as opções da R27.5 (`INTEGRAL` ou `MIXTURE`); sem elas, os estênceis da R27.4 sem mudança (ver `REGRESSION_REPORT.md`); contador `reverse_face_jacobian_onesided_columns` |

Comparação analítico × implementado × dupla × quádrupla: **NOT_RUN** nesta rodada (o caminho quádruplo do simulador
exige o restart em texto e o build real128 — ferramentas prontas desde a R27.3; tempo dedicado à causa de T3C11 e ao
custo da curva integral). Diferenças centrais não atravessam ramos: nos pontos onde só um lado é resolúvel, o estêncil
unilateral é a derivada lateral (elemento do Jacobiano generalizado).

`H4_JACOBIAN_QUAD = PARTIAL`; `H4R_JACOBIAN_QUAD = PARTIAL`; `H7R_JACOBIAN_QUAD = PARTIAL`;
`GLOBAL_JACOBIAN_QUAD = PARTIAL`.

## 2. λ₂ = 0 e transições de configuração

Sem testes dirigidos (NOT_RUN). Evidência indireta: o contador `jrev_gap_seals` (faixa `λ₂(U_M) ≤ 0 < u_g(U_M)`) foi
visitado nas janelas (T3C05: 2; T3C05 com MUSCL: 9; T4C06 com MUSCL: 24 — R27.4) sem falha associada. O critério
`u_g(U_M) ≥ 0` usa a redução escalar `j = const` através da onda de vazio (exata no limite incompressível) e a
concavidade amostrada; a verificação das condições de salto do sistema completo para essa onda não foi feita.

`JUNCTION_LAMBDA2_ZERO = PARTIAL`; `JUNCTION_LAMBDA2_NEGATIVE = PARTIAL`.

## 3. Positividade MUSCL da fase gasosa

Inalterado desde a R27.4: o limitador do gás (R18) usa o valor de face; o do líquido usa a média da célula (R27.3).
Sem violação observada. Implementação da forma pela média para o gás: NOT_RUN.

`MUSCL_GAS_POSITIVITY = PARTIAL`.
