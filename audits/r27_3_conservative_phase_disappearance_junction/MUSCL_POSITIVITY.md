# R27.3 — Positividade com reconstrução MUSCL (e tabela conjunta BDF2)

## 1. Evidência: MUSCL falhava com o limite de fluxo da R27.3

Configuração completa + `spatial_reconstruction='MUSCL'` (rótulo GFRM), binário `79a4ca6`:

| janela | resultado | diagnóstico |
|---|---|---|
| T4C06 | 6000 em +0,37 s | célula do topo: resíduo de massa líquida estagnado em 3,35e-8 com `U₁ → 7e-24`; a raiz do balanço da célula está em `U₁ < 0` |
| T4C01 | 6000 em +3,4 s | idem |

(`r273/runs/X_T4C06_GFRMc`, `X_T4C01_GFRMc`; despejo `r273/logs/DM1.nfail.csv`.)

## 2. Causa e derivação

A demonstração de positividade do Euler implícito (`BE_BDF2_POSITIVITY.md` §1) exige que o fluxo de líquido que **sai**
da célula `i` por uma face satisfaça `F₁ ≤ β Ū₁,ᵢ`, com `Ū₁,ᵢ` a **média da célula**. O limite estava escrito com o
estado da face: em primeira ordem os dois coincidem; com MUSCL o estado da face é `Ū₁,ᵢ + inclinação·Δs/2`, que pode
exceder `Ū₁,ᵢ` (e o fluxo *upwind* da face também). O limite era então mais fraco do que a condição de positividade
exatamente na célula que esvazia.

Correção (`5cd1396`): nas faces reconstruídas, com `liquid_flux_positivity='BOUND'`, `face_pair` recebe as duas médias
de célula (`u1_donor`) e aplica `F₁ ∈ [−β Ū₁,ᵢ₊₁, β Ū₁,ᵢ]`. Com o limite ativo, a linha do Jacobiano é `±β` só na
célula doadora (a regra da cadeia da reconstrução não se aplica à média). Fluxo único por face → conservativo.
Faces de primeira ordem e o modo `LIMITED` da R27.2 ficam inalterados (release idêntico bit a bit ao binário anterior
na janela T4C06 e nas regressões legadas).

Não foi necessário limitar inclinações além do `minmod` existente: com ele os valores de face de `U₁` ficam entre as
médias vizinhas (≥ 0), e a positividade da média vem do limite de fluxo.

## 3. Resultados com a correção (binário `5cd1396`; `CRITICAL_WINDOWS_ABLATION.csv`, rótulos GFRM e GFR2)

| janela | MUSCL (GFRM) | faces com limite ativo | células do riser a < 1e-10 / reenchidas | BDF2 (GFR2) | passos BDF2 / BE / reinícios por positividade |
|---|---|---|---|---|---|
| T4C06 | **concluída** (4 selos / 3 rupturas) | 93 540 | 25 / 1 | **concluída** (4 / 3) | 484 / 527 / 581 |
| T4C01 | **concluída** (12 / 11) | 133 363 | 24 / 6 | **concluída** (8 / 7) | 610 / 508 / 475 |
| T3C12 | **concluída** (2 / 1) | 90 579 | 17 / 14 | **concluída** (2 / 1) | 133 / 612 / 680 |
| T3C04 | **concluída** (1 / 0) | 76 252 | 20 / 2 | **concluída** (1 / 0) | 1560 / 639 / 728 |

Em todas: holdup mínimo 0 exato nas saídas, 0 kg de líquido pelo topo. MUSCL e BDF2 foram executados em 4 das 11
janelas (as demais: `NOT_RUN` — a fila foi reduzida depois do incidente de recursos registrado em `STATUS.md`).

BDF2: os reinícios por positividade (475–728 por janela) são a redução consistente de ordem durante os eventos prevista
em `BE_BDF2_POSITIVITY.md` §3; fora dos eventos o esquema anda em 2ª ordem. No T4C01 o número de selos difere do de
1ª ordem (8 × 12): é diferença de precisão temporal numa janela de replay, não falha de positividade.

## 4. Limitações

* O limitador de **gás** da R18 (`gas_flux_positivity='LIMITED'`) ainda usa o valor de face com MUSCL (mesmo defeito
  em princípio; sem falha observada porque o gás evanescente é pequeno e passivo). Não alterado: `NOT_RUN`.
* Ordem de convergência do MUSCL com o limite ativo não medida nesta rodada (o limite reduz localmente a 1ª ordem,
  como qualquer limitador de positividade).
* MUSCL e BDF2 combinados: `NOT_RUN`.

## 5. Status

`MUSCL_POSITIVITY = PARTIAL`: causa demonstrada e corrigida, 4/4 janelas executadas concluídas, mas 7 janelas
`NOT_RUN` e o limitador do gás com MUSCL ainda usa o valor de face.
`BDF2_POSITIVITY = PARTIAL`: 4/4 janelas executadas concluídas com redução de ordem nos eventos; 7 janelas `NOT_RUN`.
