# R27.4 — Positividade simultânea das fases com MUSCL

## Diagnóstico (pendência da R27.3)

O limite de célula doadora do **gás** (R18, `gas_flux_positivity='LIMITED'`) é escrito com o estado da face. Com MUSCL
(`minmod`), o valor de face `Ū₂,ᵢ + σΔs/2` fica entre as médias vizinhas mas pode exceder a média `Ū₂,ᵢ` da célula
doadora; o limite `F₂ ≤ β·U₂,face` é então mais fraco que a condição de positividade do Euler implícito
`F₂,out ≤ β Ū₂,ᵢ` (`BOUND_ACTIVE_SET_QUALIFICATION.md` §1). Mesmo defeito, em princípio, que o do líquido corrigido em
`5cd1396`.

## Interação entre os limitadores

Os dois limitadores atuam em componentes diferentes do mesmo fluxo de face (`F₁` e `F₂`) e não se compõem: cada um
substitui só a sua componente; `F₃` (mistura) não é limitado. A positividade de uma fase não depende do limitador da
outra. Não há interação de ativação além da partilha do mesmo `β`.

## Evidência

| corrida | MUSCL | gás mínimo nas células (kg/m³) | parada por positividade do gás |
|---|---|---|---|
| R27.3 GFRM (4 janelas) | sim | 2e-89 … 9e-19 (> 0) | nenhuma |
| R27.4 GFHM (T3C05, T4C01, T4C06, T3C12) | sim | 2e-89 … 1,2e-15 (> 0) | nenhuma (4/4 concluídas) |

## Decisão

A correção do gás pela média da célula **não foi implementada** nesta rodada: nenhuma falha observada; a alteração
mexe no Jacobiano do limitador da R18/R23 (fórmula exata com ramo de Roe) e exigiria requalificar as rodadas 18–23.
Registrada como próximo passo, com a mesma forma de `5cd1396` (`u2_donor`).

`MUSCL_LIQUID_POSITIVITY = PASS` (R27.3 + janelas GFHM). `MUSCL_GAS_POSITIVITY = PARTIAL` (sem prova para a face
reconstruída; sem violação observada).
