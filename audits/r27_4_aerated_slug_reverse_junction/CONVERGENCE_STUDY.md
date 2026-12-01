# R27.4 — Convergência (P4.6–P4.7)

**Não executada nesta rodada.** Pré-condição de P4 ("só iniciar corridas longas após confirmação dos recursos") não
satisfeita: o Windows não foi reiniciado depois da R27.3, o *pagefile* continua em 29,7 GB e C: tem 5,68 GiB livres
para um piso de 5 GiB (`R273_BASELINE_MANIFEST.md` §1). Os níveis N101/N201/N401 e Δt/4 do T3C02 (cada um 0,5–4 h de
CPU, até 0,5 GB de saída) ficam para depois do reinício.

Herdado (R27.3, T3C02 com a configuração da R27.3): Δt_max 0,0625 → 0,03125 s, período 79,48 → 79,83 s (+0,44 %),
ΔP 0,208 → 0,210 bar — dois níveis, sem ordem observada. A configuração da R27.4 não altera o T3C02 enquanto H7R não
for visitada (ver `SS1_SS2_SS3_COMPARISON.csv`).

Critérios congelados para a próxima execução (definidos antes): ≥ 3 níveis; ordem observada só se os três níveis forem
monotônicos no período, na amplitude e no comprimento da golfada; GCI só com ordem observada entre 0,5 e 2,5; alinhamento
de fase pelo primeiro selo do ciclo estabelecido; classificação pelo classificador congelado da R26.

`SPATIAL_CONVERGENCE = NOT_RUN`; `TEMPORAL_CONVERGENCE = NOT_RUN` (nesta rodada; PARTIAL herdado da R27.3).
