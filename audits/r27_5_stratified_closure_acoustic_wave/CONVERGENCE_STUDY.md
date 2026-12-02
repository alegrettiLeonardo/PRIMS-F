# R27.5 — Convergência

**Não executada** (`SPATIAL_CONVERGENCE = NOT_RUN`, `TEMPORAL_CONVERGENCE = NOT_RUN` nesta rodada).

Motivos: (1) C: com 6,3–6,6 GiB livres e o *pagefile* ainda expandido (Windows não reiniciado); (2) a curva integral
custa 2,27× e o T3C02 de 900 s com ela ocupa ~1 h de CPU por nível; (3) a prioridade da rodada foi a causa de T3C11.
Nada mudou nos dados de convergência herdados (R27.3: Δt/2 → período +0,44 %, dois níveis).

Critérios congelados (iguais aos da R27.4, para a próxima execução): ≥ 3 níveis (N51/N101/N201; Δt, Δt/2, Δt/4);
ordem observada só com sequência monotônica no período, amplitude e comprimento de golfada; GCI só com ordem entre
0,5 e 2,5; alinhamento de fase no primeiro selo do ciclo estabelecido; classificador congelado da R26; mesma curva
acústica em todos os níveis.
