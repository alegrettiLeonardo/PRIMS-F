# R27.4 — Critério da face selada `u_g(U_M) ≥ 0`

## Pergunta

A R27.3 trocou o critério legado `λ₂(U_M) > 0` por `u_g(U_M) ≥ 0` (`seal_riser_ok`). Por que isso é admissível, e
aceita estados incompatíveis?

## Derivação

Lado do riser da face selada: traço puro-líquido `α = 0` na junção, ligado ao estado `U_M` (`α_M > 0`) por uma onda
cinemática (família 2). Para a onda de vazio, `j` é invariante de Riemann da família 2 no limite incompressível; a curva
de estados é `j = const`, e o fluxo de gás é `f(α) = α u_g(α; j)`.

1. **Velocidade da onda**: o salto `0 → α_M` é um choque de velocidade
   `σ = [f]/[α] = (α_M u_g(α_M) − 0)/(α_M − 0) = u_g(U_M)` — a **velocidade da fase gasosa**, não uma velocidade
   característica.
2. **Entropia (Oleinik)**: com `f` côncava em α, um salto crescente `α_L = 0 < α_R = α_M` é um choque admissível, com
   `f′(0) > σ > f′(α_M)` (as características dos dois lados entram no choque). Em geral (f qualquer), a solução de
   entropia para `α_L < α_R` segue o envelope convexo inferior de `f` em `[0, α_M]`, e a onda mais lenta tem velocidade
   `min_{0<α≤α_M} f(α)/α = min_{0<α≤α_M} u_g(α; j)`.
3. **Direção**: a face selada exige que toda a onda entre no riser: `min_{0<α≤α_M} u_g(α; j) ≥ 0`. Para `f` côncava,
   `u_g` decresce com α e o mínimo é `u_g(U_M)`: o critério reduz-se a `u_g(U_M) ≥ 0`.

**Verificação da concavidade** (`validation/diagnostics/ss1_mesh_20261123/r274_concavity.f90`; diferenças segundas com
h = 1e-3 em α, p = 1–5,5 bar a, 9 inclinações do riser, j = −3…6 m/s; 16,2 milhões de pontos por fechamento):

| fechamento | pontos com `f″ > 0` |
|---|---|
| B1984 + VBHERM + `SHI_PROFILE` | 0 |
| B1984 + SMOOTH + `SHI_PROFILE` | 0 |
| `SHI2005` | 3 520 497 (21,7 %), α entre 0,20 e 0,998 |

**Correção desta rodada**: para `SHI2005` o critério `u_g(U_M) ≥ 0` pode aceitar estados em que parte da onda
cinemática viaja para a face (incompatível). A regra intermediária passou a valer só para a família de Bendiksen com
`SHI_PROFILE` (`drift_relation_id == 0`); com `SHI2005` volta o critério legado `λ₂(U_M) > 0` (suficiente: para α em
`[0, α_M]` não côncavo, `λ₂ > 0` não garante tudo, mas é o critério anterior, sem regressão). Implementar o mínimo de
`u_g` ao longo da curva para `SHI2005`: `NOT_RUN` (fechamento fora da configuração candidata).

O critério legado `λ₂(U_M) = f′(α_M) > 0` exige que as características do lado direito também saiam da face — é mais
forte que o necessário, porque para `f` côncava `f′(α_M) < σ`. Na faixa `f′(α_M) ≤ 0 < σ` a face selada é admissível e
era recusada (contador `jrev_gap_seals`). Para um fechamento linear em α (`f′ = σ`) os dois critérios coincidem.

## Velocidade da fase × velocidade característica

| grandeza | valor | papel |
|---|---|---|
| `u_g(U_M)` | velocidade do gás no estado `U_M` | velocidade do choque `0 → α_M` (posição da interface líquido/aerado) |
| `λ₂(U_M)` | `f′(α_M)` | velocidade das perturbações de vazio dentro da coluna aerada |

## O critério aceita estados incompatíveis?

* Com `u_g(U_M) ≥ 0`, o fluxo de gás da face é 0 e a onda cinemática viaja para o riser: compatível com a curva de ondas
  e com a física (o gás não chega à junção).
* Em `u_g(U_M) = 0` o fluxo é o mesmo das configurações reversas (zero gás): transição contínua.
* Com `u_g(U_M) < 0` o critério recusa a face selada e entra H4R ou H7R.
* Ressalva: o estado `U*` do traço é calculado na implementação pela **curva integral** da família 2 (`t1s_curvez`), não
  pela curva de Hugoniot. As duas coincidem no limite incompressível (`j = const`); com compressibilidade do gás diferem
  em O(salto de pressão ao longo da onda)², desprezível na base do riser (a onda de vazio quase não altera p). O fluxo da
  face depende do estado `U*`, não da velocidade da onda.
* Concavidade de `f` é hipótese do argumento: vale para `SHI_PROFILE` na faixa amostrada e **não** para `SHI2005`
  (tabela acima); com `SHI2005`, e com qualquer fechamento sem a forma fatorada, a face selada usa o critério legado.

## Evidência nas corridas

Contador `jrev_gap_seals` (faixa `λ₂ ≤ 0 < u_g`): 0 em todas as corridas da R27.3; ver colunas de
`CRITICAL_WINDOWS_COMPARISON.csv` para esta rodada.

`SEALED_FACE_CRITERION = QUALIFIED` (derivação; a faixa intermediária quase não é visitada nas corridas).
