# R27.3 — Convergência (T3C02, SS1, configuração completa)

Critério definido antes: ≥ 3 níveis quando viável; com 2 níveis o resultado é `PARTIAL` (só diferença, sem ordem).

## Temporal (malha N51, `dt_max_s` 0,0625 → 0,03125 s)

| corrida | t final | classe | ciclos estabelecidos | T (s) | ΔP pico a pico (bar) | `L_s` (m) | penetração máx. (m) |
|---|---|---|---|---|---|---|---|
| `Z_T3C02_GFR` (Δt_max 0,0625 s) | 900 s | SS1 | 7 | 79,48 | 0,208 | 28,88 | 2,72 |
| `Z_T3C02_GFR_dt2` (Δt_max 0,03125 s) | 700 s | SS1 | 4 | 79,83 | 0,210 | 29,02 | 2,75 |
| diferença | | | | +0,44 % | +1,0 % | +0,5 % | +1,1 % |

Os ciclos estabelecidos do nível fino têm T = 79,75–79,88 s (dispersão 0,13 s). Com dois níveis, a estimativa de erro
temporal do nível grosso é ~0,35 s supondo 1ª ordem (Euler implícito): o período "convergido no tempo" estaria perto
de 80,2 s — compatível com a tendência da R22 (T∞ ≈ 78,8 s em outra configuração e malha). Terceiro nível (Δt/4):
`NOT_RUN`.

## Espacial (N51 → N101)

`Z_T3C02_GFR_N101`: **NOT_RUN** — a fila foi interrompida pela parada preventiva de disco de 13:45 (ver
`REGRESSION_REPORT.md` §4). A R19 (estudo independente, outra configuração) mostrou período não convergido em malha
entre N51 e N401.

## Status

`TEMPORAL_CONVERGENCE = PARTIAL` (2 níveis, diferença 0,44 % no período). `SPATIAL_CONVERGENCE = NOT_RUN` →
reportado como `PARTIAL` no quadro final só pela evidência herdada; não demonstrada nesta rodada.
