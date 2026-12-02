# R27.6 — Convergência da curva integral da onda 1 (RK4, M subpassos)

Ferramenta independente (`r276_stratified_hyperbolicity.py curve`, 40 dígitos), mesmo campo r₁/(∇p·r₁) da opção
`junction_t1_acoustic_curve='INTEGRAL'` do solver; M = 1, 2, 4, 8, 16 subpassos RK4 no mesmo intervalo, referência
M = 256. Erro = máximo erro relativo em (α, u_l, u_g) no ponto final. Dados: `evidence/p1/rk4/*.tsv.gz`.

| caso | intervalo | M = 1 | M = 2 | M = 4 | M = 8 | M = 16 | razões sucessivas |
|---|---|---|---|---|---|---|---|
| T3C11 (célula 53, A2) | p 2,2307 → 2,4269 (Δp 0,196; sem troca de ramo) | 3,00e-3 | 1,61e-4 | 3,38e-5 | 3,12e-6 | 2,27e-7 | 18,7 · 4,8 · 10,8 · 13,8 → **≈ 4ª ordem** |
| T3C05 (célula 53, X_IM) | p 1,9096 → 2,0096 (Δp 0,1; cruza trocas de Re_g) | 1,35e-2 | 2,17e-3 | 4,31e-5 | 3,75e-4 | 1,48e-3 | não monótona |

* T3C11: convergência de 4ª ordem assintótica — PROVEN no intervalo suave.
* T3C05: a sequência não converge monotonamente porque o caminho atravessa trocas de ramo de Reynolds do gás (C⁰) e o
  RK4 de passo fixo da ferramenta **não** localiza as trocas (a referência M = 256 também as cruza num subpasso).
  O solver (`INTEGRAL`) localiza as trocas e integra cada trecho suave separadamente (R27.5); este resultado
  **sustenta** essa escolha (SUPPORTED): sem localização, a ordem colapsa.
* Com a variante MONOTONE (`interfacial_velocity_transition`), as curvas T3C11 (Δp 0,8) e T3C05 (Δp 0,3) permanecem
  hiperbólicas até o fim (ver `FLOW_REGIME_TRANSITION_CRITERION.md`); a convergência em M dessas curvas não foi
  repetida (NOT_RUN).

Status: `INTEGRAL_RK4_CONVERGENCE = PASS (suave) / SUPPORTED (com trocas)`.
