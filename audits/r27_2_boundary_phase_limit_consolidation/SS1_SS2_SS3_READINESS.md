# R27.2 — Prontidão para SS1, SS2 e SS3

Corridas próprias desde t = 0 (estado estacionário do próprio fechamento), fechamento V6 + `SHI_PROFILE`
(B1984/VBHERM/regra descendente + limite gasoso), `BRACKET` + `ACOUSTIC`, N51, Euler implícito, Δt_max 0,0625 s.
Classificação pelo classificador congelado da R26 (`r26_classify.py`, critérios pré-registrados: SS1 = bloqueio com
golfada ≥ s_t; SS2 = bloqueio com golfada < s_t; SS3 = penetração contínua; INDETERMINATE sem ciclo estabelecido). Classe
experimental: `R27_CASE_MATRIX.csv` (BBN 2010).

| caso | exp. | contorno do topo | t final | classe obtida | T (s) | A (bar) | golfada (m) | ciclos estab. | selos / rupturas | líquido entrando pelo topo |
|---|---|---|---|---|---|---|---|---|---|---|
| T3C02 (Tabela 3, caso 2) | SS1 | reservatório gasoso | 900 | **SS1** | 79,47 | 0,208 | 28,9 | 7 | 12 / 11 | 0 |
| T3C02 | SS1 | reservatório líquido | 900 | **SS1** (idêntico) | 79,50 | 0,208 | 28,9 | 7 | 12 / 11 | 0 |
| T3C02, R26 (BBN STEP, legado) | SS1 | legado | 1200 | SS1 | 77,80 | 0,206 | 28,5 | 10 | — | 0 |
| T3C03 | SS1 | reservatório líquido | 1500 | INDETERMINATE (2 ciclos semelhantes) | ~365 | 0,577 | 81,6 | 1 | 5 / 5 | 44,3 kg |
| T4C06 | SS2 | reservatório líquido | 600 | INDETERMINATE | — | — | — | 0 | 3 / 2 | 44,9 kg |
| T3C11 | SS3 | reservatório líquido | 600 | SS2 | 77,35 | 0,754 | 8,6 | 4 | 8 / 7 | 81,9 kg |
| T3C12 | SS3 | reservatório líquido | 900 | SS1 | 118,1 | 0,707 | 20,0 | 4 | 8 / 7 | 91,3 kg |

Referências: BBN 2010 caso 2 — experimento 85,6 s / 0,51 bar; modelo publicado 80,4 s / 0,22 bar.

## Leitura

- **SS1 de referência**: ciclo fisicamente consistente desde t = 0, com o contorno de conexão exposta ao gás, conservação
  no arredondamento (balanço de líquido ≤ 4·10⁻¹⁰ kg) e mecanismo identificado (bloqueio, golfada maior que o riser, sopro,
  recessão sem retorno de líquido pelo topo). O período sobe 1,7 s em relação à R26 (mudança constitutiva: forma de
  Bendiksen 1984 + limite gasoso), sem nenhum ajuste.
- **Demais casos**: só correm com a conexão submersa, recebendo do reservatório 44–91 kg de líquido em 600–1500 s — o
  resultado depende de uma hipótese de contorno não documentada. Com a conexão exposta, as janelas críticas desses casos
  param no esvaziamento da célula do topo (`GAS_RESERVOIR_QUALIFICATION.md`).
- **Classe**: T3C11 e T3C12 (SS3 no experimento) saem SS2 e SS1 — bloqueio em todo ciclo onde o experimento tem penetração
  contínua de gás. T4C06 e T3C03 não estabelecem ciclo no tempo rodado.
- Convergência de malha e de tempo: não feita para as corridas desta rodada (N51 apenas). Convergência de ciclo: 7
  ciclos estabelecidos em T3C02; 1–4 nos demais.

## Vereditos

`SS1_READINESS = NOT_READY` — um caso SS1 (T3C02) está pronto; os outros SS1 dependem do esvaziamento do topo (conexão
exposta) ou de líquido externo não documentado (conexão submersa).
`SS2_READINESS = NOT_READY` — nenhum ciclo SS2 estabelecido; dependente de líquido externo.
`SS3_READINESS = NOT_READY` — os dois casos SS3 rodados não reproduzem a classe; dependentes de líquido externo.
`CAMPAIGN_41_CASES = BLOCKED` — até o esvaziamento de célula estar resolvido (conexão exposta) ou a geometria do
separador estar documentada (conexão submersa).
