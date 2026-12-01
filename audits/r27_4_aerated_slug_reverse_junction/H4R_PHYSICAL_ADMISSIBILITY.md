# R27.4 — Bendiksen espelhado (H4R/H7R): convenções e admissibilidade física

## Definição implementada (`module_find.f90` l. 458–465, `module_jacobian.f90` l. 100–101)

`BENDIKSEN_MIRROR`: a relação do riser (`drift_q_si`, forma fatorada) avaliada com `j → −j`, `θ → −θ` e o resultado
com sinal trocado: `Q(j, e; θ) = −Q_riser(−j, e; −θ)`, logo `u_g = −g_riser(−j; −θ)`.

## Demonstração: é a mesma correlação, não uma extrapolação

Reflexão da coordenada axial `s′ = −s`: toda velocidade axial troca de sinal (`u′ = −u`, `j′ = −j`) e a inclinação em
relação à horizontal, medida no sentido de `s′`, troca de sinal (`θ′ = −θ`). Uma lei física de deslizamento escrita
corretamente em qualquer orientação satisfaz `u′_g = g(j′; θ′)`; de volta à coordenada original,
`u_g = −g(−j; −θ)`. A relação espelhada é, portanto, a **própria** relação de Bendiksen expressa na coordenada em que a
bolha sobe no sentido positivo — não supõe simetria entre escoamento ascendente e descendente: a assimetria está dentro
de `g` (ramo `j′ > 0`, ramo descendente `j′ < 0` da regra `B1984`).

## Aplicação à junção da bancada

| item | valor |
|---|---|
| inclinação do oleoduto | θ = −2° (desce em direção à junção) |
| coordenada espelhada | θ′ = +2°: a bolha **sobe** para montante (sentido `−s`) |
| líquido que cai do riser para o oleoduto | `j < 0` → `j′ > 0`: escoamento co-corrente ascendente na coordenada espelhada |
| faixa medida por Bendiksen (1984) | −30° … 90°, escoamento nos dois sentidos — θ′ = +2° está dentro |
| ramo usado nas janelas | `j′ > 0` na maioria dos estados H4R/H7R (líquido descendo do riser) |

Consequências:
* **Orientação da bolha**: bolha alongada no topo do tubo, nariz para montante; a velocidade de deriva é a de
  tubo quase horizontal (≈ 0,54 √(gD) cos θ′ + 0,35 √(gD) sin θ′ na forma B1984).
* **Fluxo descendente no riser**: H4R/H7R não usam o espelho no riser; o riser usa seu próprio fechamento (ramo
  descendente `B1984` quando `j < 0`).
* **Velocidade de propagação**: a velocidade do gás na ponte é `u_g = j + eQ`; com `j < 0` grande (−1,4 m/s em T3C05)
  e deriva para montante, `u_g < 0`: o gás entra no oleoduto — coerente com `F_g < 0` exigido pela configuração.

## Propriedades matemáticas (forma fatorada, mesmas do riser)

* Recuperação: `∂H/∂j = ρ_m − W Q_j` com `Q_j` do espelho = `Q_j` do riser em `(−j, −θ)` (a regra da cadeia troca dois
  sinais): a condição de unicidade/hiperbolicidade é a do riser no ponto espelhado.
* Hiperbolicidade: o espectro de `∂F/∂U` do estado espelhado é o espectro do estado do riser em `(−j, −θ)` com sinais
  trocados e ordem invertida (`λ_k ↔ −λ_{4−k}`), porque a reflexão é uma transformação de semelhança de `∂F/∂U` (troca de
  sinal de `U₃` e da coordenada). Logo a hiperbolicidade amostrada do riser em θ = 2,33° (mapa da R27.3, 3,24 M estados,
  inclinação mínima da malha 2,334°) cobre o espelho em θ = −2,33°; θ = −2,0° está 0,33° fora da malha (não amostrado).
* Derivadas constitutivas: as do riser, por regra da cadeia; verificadas no teste unitário da R27.3 só para o riser.

## Limitações

* Bendiksen descreve **uma** bolha alongada em líquido; a ponte aerada contém gás distribuído com fração até 0,4 (estado
  `U_A` em T3C05). É a extensão de menor alcance disponível (sem parâmetro novo), não uma correlação de golfada aerada
  validada para α ~ 0,4 em tubo quase horizontal.
* O limite gasoso (`SHI_PROFILE`) incluso na relação do riser também é espelhado; não há dado que o qualifique no
  oleoduto.
* Inclinação θ′ = 2°: próxima da horizontal, onde a assimetria ascendente/descendente de Bendiksen é pequena e a
  deriva é dominada pelo termo `cos θ`.

`H4R_PHYSICAL_ADMISSIBILITY = PARTIAL`: convenções e invariância demonstradas; aplicabilidade a ponte aerada com
α ~ 0,4 não validada experimentalmente.
