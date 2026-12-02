# Convergência espacial e temporal (P3.3–P3.5)

## Estado

| ID | Atividade | Estado | Motivo / evidência |
|---|---|---|---|
| P3.1 | GAS em fase evanescente | **PARTIAL** (R26: positividade PASS para qualquer β; precisão do `GAS` O(Δs), +1,28/+0,69/+0,48 s em N51/101/201); variante "GAS só em faces evanescentes" **não implementada** | relatório R26 § 4.1 |
| P3.2 | coluna U₃ da célula 64 em quádrupla | **NOT_RUN** | exige leitura do restart binário com frentes no binário quádruplo (ver `MUSCL_JACOBIAN_QUAD_AUDIT.md`) |
| P3.3 | travamento temporal | **PARTIAL** — mecanismo identificado na R26 (passo fixo ⇒ período discreto = número inteiro de passos, resolução ±Δt/2); teste discriminante com Δt incomensuráveis **NOT_RUN** (prioridade do portão de regressão) | relatório R26 § 5.1 |
| P3.4 | convergência SS2 | **NOT_RUN** | custo: 3 níveis × 2 esquemas × ciclos de 30–60 s após 650 s; o mapa de 41 casos ocupou os 4 slots |
| P3.5 | convergência em outra pressão | **NOT_RUN** | idem |
| P3.6 | N401 | perfilamento executado (ver `N401_PERFORMANCE.md`); otimização **NOT_RUN** | |

## Resultado disponível (caso 2, SS1, R26 — mantido)

BDF2/MUSCL, critério de ciclo da R19 (≥ 5 ciclos estabelecidos):

| N | Δt = 0,0625 | 0,03125 | 0,015625 | 0,0078125 |
|---|---|---|---|---|
| 51 | 78,498 | 78,750 | 78,844 | 78,850 |
| 101 | 78,577 | 78,747 | 78,865 | — |
| 201 | 78,744 | 78,841 | — | — |

- **T∞ = 78,88 ± 0,07 s, A∞ = 0,2128 ± 0,0005 bar** (extrapolação de Richardson com a ordem observada; incerteza =
  dispersão entre extrapolações por pares).
- Euler/MUSCL N51: 78,000 / 78,437 / 78,642 s (ordem 1,09); BDF2 ordem aparente 1,42 (reinícios de histórico nos eventos
  de frente, cujo número cresce com N: 400 / 792 / 1562).
- Erro espacial do período abaixo do quantum de Δt de N51 a N201; frente e etapas do ciclo convergem com p ≈ 1,9.
- N401 INDETERMINATE (custo, ≈ 37 h).

**Discriminação (P3.3)**, pela classificação pedida: o erro do período no caso 2 é **TEMPORAL_ERROR** dominante
(+0,9 s em Euler N51 Δt 0,0625; ~0,4 s em BDF2) com travamento de fase em múltiplos de Δt; o **SPATIAL_ERROR** fica
abaixo do quantum de Δt; não há CLOSURE_ERROR nem JUNCTION_ERROR no ciclo do caso 2 (todas as faces convergem, F₁ da
junção ≥ 35 kg m⁻² s⁻¹, Fr_j < 3,495).

## O que a R27 acrescenta

- As corridas do mapa R27 são todas N51, Euler/Roe, Δt 0,0625 (mesmo protocolo congelado da R26). Os períodos do mapa
  carregam, portanto, o erro temporal de Euler (≈ 1 % no caso 2) e **não** estão convergidos em malha nem em tempo; a
  coluna CONVERGENCE de `R27_CASE_MATRIX.csv` diz isso caso a caso.
- Os novos ciclos das famílias A e B (ex.: T3C03, T = 353,6 s; T3C12, 111,0 s) não têm estudo de convergência próprio:
  são **resultados não convergidos** (EXPLORATORY quanto ao valor do período; a classificação de regime é a do
  classificador congelado).
