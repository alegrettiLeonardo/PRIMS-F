# R27.7 — P1: conformidade com o modelo de Burr e seleção dos fechamentos

Conforme a seção 6 do pedido, as auditorias conclusivas de rodadas anteriores **não** foram repetidas. Esta nota
consolida o que vale para a R27.7 e o que mudou. Rastreabilidade equação → código → teste em
[BURR_TRACEABILITY.csv](BURR_TRACEABILITY.csv).

## 1. Modelo governante

Drift-flux de Burr com inércia completa da mistura (U₁ = (1−α)ρ_l, U₂ = αρ_g, U₃ = U₁u_l + U₂u_g), EOS isotérmica
do gás (ρ_g = p/c_g²) e linear do líquido. Nenhuma equação foi alterada na R27.7. A rodada acrescentou apenas uma
regra de **seleção** do fechamento algébrico (célula de frente e traço da junção).

## 2. Critério de transição (P1.3): Eq. (15) contra Eqs. (53)–(54)

Auditado na R16 (`docs/PRIMSF_R16_DYNAMIC_BURR_MOVING_LIQUID_FRONT_SS1.md` §2, com cálculo a 40 dígitos):

- As três formas implementadas têm a estrutura u_crit = (1 − h_L/D) √[(ρ_l − ρ_g) g cos θ A α / den]:
  `PRINTED` (den = ρ_l S_l, Eq. 15 impressa), `BURR53` (ρ_g S_l, Eqs. 53–54) e `TAITEL_DUKLER` (ρ_g S_i).
- As razões entre elas são exatas: `BURR53`/`PRINTED` = √(ρ_l/ρ_g) e `TAITEL_DUKLER`/`BURR53` = √(S_l/S_i). A
  "inconsistência dimensional" é a troca de ρ_l por ρ_g no denominador da Eq. (15) impressa. As duas formas são
  dimensionalmente corretas (velocidade), mas só a forma com ρ_g corresponde ao mecanismo de Bernoulli do gás
  sobre a crista da onda. A forma adimensional, multiplicada por ω_u, coincide com a dimensional a 2,5e-41.
- **Selecionado:** `TAITEL_DUKLER` (padrão da opção dinâmica). Com a Eq. (15) impressa, 50 das 51 células já estão em
  deriva no estado estacionário de SS1 (R16), o que contradiz o regime estratificado observado na tubulação.

## 3. Contracorrente e refluxo (P1.4)

O critério é aplicado sobre o **candidato estratificado** do estado, com u_g e u_l com sinais, e o termo
de Bernoulli depende de u_g². Portanto o critério é definido em escoamento descendente e contracorrente, com uma
condição: o candidato estratificado precisa existir (fase ausente: st = 2 mantém o estratificado; sem candidato,
deriva). Ele não é um critério de Kelvin–Helmholtz viscoso. A R27.6 mostrou que IKH e X_TD do traço de T3C05 na
reabertura são concordes (−48,8 e 599). Na junção, o traço tem j < 0 na reabertura e no *fallback* (T3C11:
j_trace ≈ −1,12 m/s). `COUNTERCURRENT_APPLICABILITY = PARTIAL`: aplicável ao candidato, mas sem validação
experimental específica em contracorrente.

## 4. BHAGWAT_AZEVEDO2015 (P1.5) e seleção (P1.6)

- O fechamento 3 segue a implementação documentada nas rodadas 15–16, a partir de Azevedo (2015). A publicação
  original de Bhagwat & Ghajar **não** foi reconferida nesta rodada: `BHAGWAT_ORIGINAL_FIDELITY = NOT_VERIFIED`.
- O domínio da correlação, como implementada, exige j > 0 e j_l, j_g ≥ 0. O traço da junção opera com j < 0 nos
  eventos críticos, portanto Bhagwat não é adequado ao traço. Ele fica como ablação.
- **Selecionado para o oleoduto e o traço: Bendiksen (`closure_pipe_drift=2`)**. A física é a de bolhas de Taylor e
  golfadas, coerente com a região intermitente de Taitel–Dukler. A forma B1984 tem ramo descendente
  (`bendiksen_downflow='B1984'`) e já é o fechamento do riser no conjunto qualificado R27.4.

## 5. MONOTONE

Não promovido a padrão (`MONOTONE_DEFAULT = NOT_PROMOTED`). A R27.6 mostrou que ele não altera os desfechos.
