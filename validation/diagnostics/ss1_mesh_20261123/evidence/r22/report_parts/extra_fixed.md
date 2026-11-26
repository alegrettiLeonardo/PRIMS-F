@@RESERVOIR_TABLE
Fixtures: estado estacionário barotrópico N51 (`U_BEN_N51_dp250`) com a pressão do separador elevada em t = 0.

| Corrida | P_s (bar) | Saída | α do reservatório | Resultado |
|---|---:|---|---:|---|
| `XR_REFUSE` | 2,28 | `REFUSE` (padrão) | — | propostas de Newton recusadas com 3132 (dado de contorno necessário) em 0,570 s, quando a onda de vazio inverte |
| `XR_RES_BE` | 2,28 | `RESERVOIR` | 0,95 | recusado com 3133: estado do reservatório fora do domínio regular de Bendiksen (α C₀ > 1) |
| `XR_BE_a05` | 2,28 | `RESERVOIR` | 0,05 | refluxo aceito de 0,576 a 0,670 s (j_g mín. −0,0067 m/s, j_l mín. −0,386 m/s na saída); balanço global por passo ≤ 9,9·10⁻¹⁴ kg (líquido), 2,1·10⁻¹⁶ kg (gás), 2,3·10⁻¹⁰ relativo (momento); parada em 0,670 s com 3621 na **junção** |
| `XR_BE_a50` | 2,28 | `RESERVOIR` | 0,50 | idem, parada em 0,669 s (3621 na junção) |
| `XR_BDF2_a05` | 2,28 | `RESERVOIR`, BDF2 | 0,05 | idem, 0,628 s (3621) |
| `XR_MUSCL_a05` | 2,28 | `RESERVOIR`, MUSCL | 0,05 | idem, 0,663 s (3621) |
| `XR_P214000_*` | 2,14 | ambos | 0,05 | 3621 na junção em 2,128 s **antes** de qualquer refluxo na saída (j_g mín. +0,0375 m/s) |
| `XR_P218000_*` | 2,18 | ambos | 0,05 | 3621 na junção em 1,359 s; j_l na saída chega a −0,117 m/s com j_g > 0 (uma só característica entra: aceito pelo contorno padrão) |

Qualificado: entrada em refluxo (saída → refluxo) com Euler, BDF2 e MUSCL, fluxo único por face, conservação e
positividade no intervalo de refluxo. **Não qualificado: refluxo → saída, TRACE/SUBCELL e restart em refluxo**
(BLOCKED pela junção, status 3621). O gate P1.1 fica **PASS para o 3133 do SS1** (causa removida) e
**EXPLORATORY/BLOCKED para o contorno de reservatório**.
@@FLUX_TABLE
**Arredondamento do fluxo gasoso: PASS.** Teste unitário `tests/test_structured_gas_row.f90` (1010 verificações,
96 estados, 24 faces): com `STRUCTURED` o fluxo gasoso de Roe entre dois estados diluídos é homogêneo de grau 1
na escala do gás (variação relativa 8,9·10⁻¹⁶ entre as escalas 10⁻³⁰ e 10⁻²², contra 5,4·10⁶ com LAPACK); os
fluxos de líquido e de momento mudam 2,2·10⁻¹⁶ relativo; os autovalores e as demais componentes são idênticos
bit a bit. A fixture 9623 passa.

**Resíduo gasoso em escala de fluxo (`gas_residual_scale='FLUX'`): FAIL, com a causa reatribuída.**

| Corrida | Fluxo gasoso | Autovetores | Resultado |
|---|---|---|---|
| `X_FLUX_LAPACK` | `LIMITED` | LAPACK | Newton sem decréscimo em 59,9992 s |
| `X_FLUX_SGR` | `LIMITED` | `STRUCTURED` | idem, 59,9994 s |
| `X_FLUXUP_LAPACK` | `LIMITED_UP` | LAPACK | idem, 59,9945 s |
| `X_FLUXUP_SGR` | `LIMITED_UP` | `STRUCTURED` | idem, 59,9945 s |

O estado rejeitado mostra a causa: fase selada, cauda de gás no riser com U2 = 6,6·10⁻²⁷ na célula 54 e
1,1·10⁻¹⁵ na célula 55 (11 ordens de grandeza entre vizinhas). O resíduo do gás na célula 54 estaciona em
6,7·10⁻⁶ da escala (conteúdo + vazão) com Δt reduzido a 10⁻⁸ s. Não é arredondamento (o fluxo com `STRUCTURED`
tem erro ∝ U2 e o resultado não muda): na face 54|55 os termos de dissipação de Roe proporcionais ao gás da
célula **vizinha** (|A|₂₁ ΔU1 + |A|₂₃ ΔU3 ~ 10⁻²⁰) são muito maiores que o conteúdo da célula doadora, o limite de
célula doadora do fluxo `LIMITED` fica ativo e a sua derivada (dψ/dU) não está no Jacobiano (lacuna conhecida
da rodada 19). A leitura da rodada 20 ("piso de arredondamento ~3·10⁻²⁰") estava errada na causa: 3·10⁻²⁰ é o
tamanho legítimo desses termos, não ruído. A correção é a derivada do limitador (ou um fluxo de gás a montante
exato nas faces com salto de muitas ordens), **não implementada**. Com a escala padrão (`FLOOR`) o ciclo não é
afetado: o resíduo absoluto dessas células é ≤ 10⁻¹⁸ kg por passo.
@@JAC_TABLE
  | Passo interno de `front_cell_jac` | Auditoria h = 10⁻⁵ | h = 10⁻⁸ | h = 10⁻¹⁰ |
  |---|---:|---:|---:|
  | 10⁻⁵ | 6,97·10⁻⁸ | 5,83·10⁻⁶ | 7,75·10⁻⁶ |
  | 10⁻⁶ (código) | 6,96·10⁻⁸ | 5,83·10⁻⁶ | 7,75·10⁻⁶ |
  | 10⁻⁷ | 4,54·10⁻⁷ | 5,31·10⁻⁶ | 7,23·10⁻⁶ |
  | estimativa de erro da referência | 7,1·10⁻⁶ | 1,6·10⁻⁵ | 3,4·10⁻⁴ |
