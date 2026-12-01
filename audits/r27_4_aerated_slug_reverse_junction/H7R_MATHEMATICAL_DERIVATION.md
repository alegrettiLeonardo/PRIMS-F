# R27.4 — Configuração H7R: ponte líquida aerada por penetração reversa de gás

Modelo: drift-flux de três equações do PRIMS-F, `U = (U₁, U₂, U₃) = (ρ_l e, ρ_g α, ρ_l e u_l + ρ_g α u_g)`, `e = 1 − α`,
fluxo `F = (U₁u_l, U₂u_g, U₁u_l² + U₂u_g² + Π p)`, termos de inércia completos; fontes (gravidade, atrito) de
comprimento nulo não entram nas condições de salto. Junção = face estacionária entre o oleoduto (fechamento
estratificado, θ = −2°) e o riser (fechamento do riser com limite gasoso). Notação das ondas: 1 (acústica, para a
esquerda), 2 (cinemática, velocidade de vazio), 3 (acústica, para a direita).

## 1. Configurações existentes (R17–R27.3) e a lacuna

| | lado do oleoduto | face | lado do riser | condição que a seleciona |
|---|---|---|---|---|
| H4 | onda 1 → `U_L*` (estratificado) | `F(U_L*) = F(U_R*)` | onda cinemática → onda 3 | `g₀ = F_g(U_L*) > 0`: gás do oleoduto passa |
| H7 | onda 1 → `U_L1`; frente `s ≤ 0` → `U*` líquido | `F(U*)` com `U₂* = 0` | `U*` → onda cinemática `0 → α_M` → onda 3 | `g₀ ≤ 0` e lado do riser selado admissível |
| H4R | onda 1 → onda cinemática para a esquerda → `U_L*` | `F(U_L*) = F(U_M)`, `F_g < 0` | só onda 3 | `u_g(U_M) < 0` e o fechamento do estado esquerdo aceita o gás |
| **H7R** (nova) | onda 1 → `U_L1`; **frente `s ≤ 0` → `U_A` aerado** | `F(U_A) = F(U_M)`, `F_g < 0` | só onda 3 | ponte existe (`g₀ ≤ 0`, `s ≤ 0`) mas `u_g(U_M) < 0` |

Lacuna (R27.3, PROVEN por varredura na janela T3C05 em t = 40,879 s): a ponte H7 resolve (`s = −0,627` adim.) mas
`u_g(U_M) = −0,857 < 0` com `α_M = 0,397`: o gás do traço do riser **desce** para a face; a face selada exigiria que esse
gás formasse uma onda cinemática para dentro do riser, que viaja na direção errada. H4R com o fechamento estratificado
no traço do oleoduto não tem raiz (para `z ≥ 0,6`, `F_g(U_L*) ≈ −0,08…−0,14` contra `F_g(U_M) ≈ +0,004`; para `z ≤ 0,55`
o sistema interno não tem solução). O gás que desce precisa entrar **na ponte**, não na camada estratificada.

## 2. Estrutura de ondas de H7R

```
 U_L ──onda 1── U_L1 ──frente s── U_A │ U_M ──onda 3── U_R
     (λ₁<0)   (estratificado)   (aerado, Bendiksen espelhado)   (riser)
```

* `U_L1 = W₁(U_L; p_L1)`: curva da onda 1 do fechamento do oleoduto (`t1s_curvep`, família 1).
* `U_M = W₃(U_R; p_M)`: curva da onda 3 do riser (família 3).
* `U_A`: estado constante entre a frente e a junção, com o fechamento de **bolha alongada em coordenada espelhada**
  (`BENDIKSEN_MIRROR`, ver `H4R_PHYSICAL_ADMISSIBILITY.md`).
* Frente: descontinuidade de fechamento (estratificado → golfada aerada) com as **três** condições de Rankine–Hugoniot.
* Junção: face estacionária, continuidade dos três fluxos.

Incógnitas: `v = (p_L1, p_M, s, U₁_A, U₂_A, U₃_A)` — seis. Equações — seis:

```
 frente:  s (U_A − U_L1) = F(U_A) − F(U_L1)        (líquido, gás, quantidade de movimento da mistura)
 junção:  F(U_A) = F(U_M)
```

Nenhuma continuidade de variável primitiva é imposta; só fluxos e saltos conservativos. O fluxo da face é
`F* = F(U_A) = F(U_M)` (único, conservativo por construção).

Contagem característica (Lax generalizada): três ondas saem da junção (1, frente, 3), três condições na junção mais três
na frente fecham seis incógnitas. Igual a H4R, com a onda cinemática estratificada substituída pela frente de troca de
fechamento.

## 3. Admissibilidade

| condição | significado |
|---|---|
| `s ≤ 0` | a frente está no oleoduto (a ponte cresce para montante ou está parada) |
| `λ₁(U_L1) < s` | a onda 1 está à esquerda da frente |
| `λ₂(U_L1) > s` | o gás estratificado alcança a frente (frente compressiva do lado esquerdo, como em H7) |
| `λ₁(U_A) < 0` | o estado da ponte é alcançado pela onda acústica que sai da junção |
| `λ₃(U_M) > 0` | a onda 3 entra no riser |
| `F_g(U_A) < 0`, `U₁_A, U₂_A > 0` | gás entra no oleoduto; estado físico |
| (relatado) `λ₂(U_A) ≤ 0` | características de vazio da ponte voltam para a frente; aceito mas contado quando positivo (`h7r_fail(4)`) |

## 4. Limites e transições

* **H7R → H7**: quando `u_g(U_M) → 0⁻`, `F_g(U_M) → 0`, logo `U₂_A → 0`: `U_A` tende ao estado líquido `U*` e as seis
  equações reduzem-se às de H7 (`s = u_g(U_L1)` pela condição de gás com `U₂* = 0`). O fluxo é contínuo na transição.
  Na implementação, a transição é decidida pelo sinal de `u_g(U_M)` — o mesmo teste que separa a face selada da reversa
  (`SEALED_FACE_CRITERION.md`).
* **H7R ↔ H4R**: H4R quando o estado do oleoduto junto à face aceita o gás com o seu próprio fechamento; H7R quando a
  ponte existe (`g₀ ≤ 0`). Na implementação H7R é tentada dentro do ramo H7 (`g₀ ≤ 0`); H4R continua a ser tentada
  quando todo o `t1s_face` é recusado.
* **λ₂ = 0**: nenhuma das condições acima usa `λ₂(U_M)`; o cruzamento de `λ₂(U_M)` por zero não muda a configuração
  (a decisão é por `u_g(U_M)`).

## 5. Existência e unicidade

Não há prova geral. Evidência: Newton amortecido de seis incógnitas, partindo da solução H7 com o gás do traço do riser
levado para a ponte à velocidade `u_g(U_M)`; nas janelas, 98 % das tentativas convergem (ver
`H7R_FORTRAN_IMPLEMENTATION.md`). Unicidade não demonstrada; a solução aceita é a que o Newton alcança a partir do
estado H7 contínuo (continuação a partir de `u_g(U_M) = 0`).

## 6. O que H7R não resolve

O fluxo `F(U_A)` entra na última célula do oleoduto, que continua com o **fechamento estratificado**: a região aerada
existe na solução de Riemann da face, mas não é representada como região de células com fechamento de golfada
(ver `AERATED_SLUG_ARCHITECTURE_DECISION.md`).
