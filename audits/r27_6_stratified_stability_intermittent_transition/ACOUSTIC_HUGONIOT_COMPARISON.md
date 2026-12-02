# R27.6 — Curva integral × locus de Hugoniot da família 1 (junção oleoduto–riser)

Ferramenta: `r276_stratified_hyperbolicity.py curve | hugoniot` (40 dígitos). Estado esquerdo U₀ = célula 53 do oleoduto
(última célula antes da junção); estado direito U* ao longo da família 1 com p* > p₀ (compressão pedida pela junção).
Dados: `evidence/p1/curve_*.tsv.gz`, `hug_*.tsv.gz`. Figuras: `plots/eigenvalues_along_1wave_T3C11.png`,
`plots/eigenvalues_along_1wave_T3C05.png`, `plots/hugoniot_vs_integral_curve.png`.

## 1. Natureza da onda pedida pela junção

* Ao longo da curva integral, λ₁ **cresce** com p (T3C11: −549,7 em p₀ = 2,231 → ≈ −22,5 em p = 2,53). Para U₀ à
  esquerda e p* > p₀ a onda 1 é, portanto, uma **rarefação** admissível (λ₁ cresce da esquerda para a direita), e não um
  choque.
* Hugoniot (Rankine–Hugoniot com 3 leis de conservação + R(U*) = 0, continuação em p*):

| estado U₀ | pontos | Lax 1-choque λ₁(U*) < s < λ₁(U₀) satisfeito | s > λ₁(U₀) | Liu | ramo não hiperbólico |
|---|---|---|---|---|---|
| T3C11 iterado (A2) | 160 (p* até 3,03) | **0** | 160 | 1 (só no primeiro ponto) | 0 |
| T3C05 aceito (X_IM) | 150 | **0** (1 ponto não avaliável) | 148 | 1 | 1 |
| T3C05 iterado (X_IM) | 150 | **0** | 150 | 1 | 0 |
| T3C11 aceito (A) | — | continuação não convergiu no 1º passo (|R| 3,9e-10 > tolerância) | — | — | — |

Exemplo T3C11: λ₁(U₀) = −271,5; em p* = 2,232, s = −267,6 > λ₁(U₀). O ramo de Hugoniot é inadmissível em todo o
intervalo (seria um "choque de expansão").

## 2. Resposta às perguntas P1

* **A substituição da curva integral pela de Hugoniot resolve?** **Não (PROVEN para os estados críticos).** O ramo de
  Hugoniot existe e é hiperbólico, mas viola Lax em todos os pontos: usá-lo injetaria uma descontinuidade não física.
  A escolha da R27.5 (`INTEGRAL` = rarefação exata) é a correta para p* > p₀.
* **Onde a curva integral falha?** Na entrada da faixa 2000 < Re_l < 2200 (ver `HYPERBOLICITY_DOMAIN_MAP.md`). Com os
  ramos de Reynolds congelados a curva prossegue hiperbólica até p = 3,03 (T3C11), acima do p_L* ≈ 2,89 pedido pela
  junção na R27.5.
* **Perda de não linearidade genuína:** λ₁ atinge um máximo perto de p ≈ 2,53 (T3C11, u_l → 0). Acima dele a família 1
  deixa de ser genuinamente não linear; uma solução de Riemann completa exigiria onda composta (rarefação + choque de
  contato de Liu). Não implementado: a junção só precisa disso depois da perda de estratificação física (IKH < 0 já em
  p = 2,46), região em que o fechamento estratificado não deve ser usado (ver `FLOW_REGIME_TRANSITION_CRITERION.md`).

Status: `ACOUSTIC_HUGONIOT_COMPARISON = PASS`; `HUGONIOT_RESOLVES = NO`.
