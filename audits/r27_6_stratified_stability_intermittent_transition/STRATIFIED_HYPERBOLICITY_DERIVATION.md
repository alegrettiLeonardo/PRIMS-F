# R27.6 — Hiperbolicidade do fechamento estratificado: derivação independente

Ferramenta: [r276_stratified_hyperbolicity.py](../../validation/diagnostics/ss1_mesh_20261123/r276_stratified_hyperbolicity.py)
(diagnóstico; não usada pelo solver). Independente do código do solver: EOS e recuperação de pressão próprias,
transcrição própria do fechamento (Burr eq. 8 = Barnea & Taitel 1992 eq. [4] × A/(πD)), derivadas numéricas em
precisão estendida (mpmath, 40 dígitos), **sem** usar o Jacobiano analítico `DFduj` do solver.

## 1. Formulação (adimensional, escalas do solver)

ω_P = P_l0, ω_ρ = ρ_l0, ω_u = max(j_l, j_g) (`adimensionalizar`); Π = ω_P/(ω_ρ ω_u²) (T3C11: ω_u = 0,48 m/s, Π = 441,08).

* Variáveis primitivas W = (α, p, u_l, u_g), com a restrição algébrica do fechamento R(W) = 0.
* U(W) = ((1−α)ρ_l(p), αρ_g(p), U₁u_l + U₂u_g); ρ_l = 1 + (p−1)/C_l², ρ_g = p/C_g² (isotérmico).
* F(W) = (U₁u_l, U₂u_g, U₁u_l² + U₂u_g² + Πp). As fontes (atrito de mistura, gravidade) não entram na parte principal.
* M = ∂U/∂W (3×4) e B = ∂F/∂W (3×4) analíticos; c = ∇_W R por diferenciação numérica de alta precisão.

Velocidades características: δW ≠ 0 com (B − λM)δW = 0 e c·δW = 0, isto é,

    det P(λ) = 0,   P(λ) = [ B − λM ; c ]  (4×4)  →  d₃λ³ + d₂λ² + d₁λ + d₀ = 0

Os coeficientes saem de quatro avaliações exatas de det P (Vandermonde); com a cúbica mônica (a₂, a₁, a₀):

    Δ = 18 a₂a₁a₀ − 4 a₂³a₀ + a₂²a₁² − 4 a₁³ − 27 a₀²

Δ > 0: três velocidades reais distintas (hiperbólico estrito); Δ < 0: um par complexo (perda de hiperbolicidade).
Autovetor à direita: vetor nulo de P(λ) (SVD); para a curva integral da família 1, dW/dp = δW/δp.

## 2. Verificação cruzada

| verificação | resultado |
|---|---|
| autovalores do pencil restrito × autovalores de A = ∂F/∂U obtido por diferenças centrais de F(W(U)) com recuperação em 40 dígitos (todas as células do oleoduto, 4 estados, aceitos e iterados) | diferença relativa máx. **1,3e-25 a 3,9e-25** (coluna `maxdiff_A` em `evidence/p1/states_*.tsv`) |
| λ da célula 53 em T3C11 (iterado de Newton) × tabela R27.5 (`dbg17`, solver em dupla) | −271,5 / 2,72 / 268,7 × −274 / 2,77 / 272 para o estado R27.5 (α 0,675, u_g −6,49): mesma assinatura |
| margens de estabilidade em Fortran (`stratified_kh_margins`, derivadas analíticas do solver) × mpmath | 56/56 verificações em tolerância relativa 1e-9 (`tests/test_stratified_kh.f90`) |
| quádrupla precisão do simulador | **NOT_RUN** (substituída por 40 dígitos na ferramenta independente; o objetivo — sinal de Δ — não depende da precisão: Δ ~ 1e13–1e20 nos estados aceitos) |

## 3. Unicidade da recuperação

Varredura de u_g em 401 pontos (malha senh, |u_g| ≤ máx(50, 20|U₃/(U₁+U₂)|)) com bissecção em 40 dígitos: **uma raiz**
em todas as células do oleoduto dos quatro estados (aceitos e iterados rejeitados). Raízes múltiplas do equilíbrio a
velocidades superficiais fixas (Barnea & Taitel 1992) aparecem só ao longo da curva da onda (coluna `holdup_nroots`
2–3), não nas células.

Status: `STRATIFIED_HYPERBOLICITY_DERIVATION = PASS` (derivação independente, verificada por dois caminhos).
