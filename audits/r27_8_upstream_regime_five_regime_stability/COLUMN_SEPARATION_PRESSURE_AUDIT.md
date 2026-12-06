# R27.8 — Pressão de 0,095 bar e separação de coluna (P2.2)

## 1. O evento histórico

R27.6, `r276/runs/D_T3C11_330` (INTEGRAL, restart em 102,2 s de uma trajetória PIECEWISE): p na base do riser cai a
0,0948 bar a, contra P_sep = 2,010 bar a, e a corrida para com 9621 em 258,570 s. Uma pressão absoluta de 0,095 bar
na base de um riser cheio de líquido abaixo de um separador a 2 bar a só seria física com separação de coluna
(cavitação/vaporização). O modelo não tem vapor (gás isotérmico sem mudança de fase), e esse estado corresponde à
extrapolação da equação de estado do líquido para pressões quase nulas. É inadmissível para o modelo.

## 2. O que a R27.8 verificou

| corrida | trajetória | p mínima na base (bar a) | quando | parada |
|---|---|---|---|---|
| D_T3C11_330 (R27.6) | restart 102,2 s | 0,095 | 258,57 s | 9621 |
| V5/JC_T3C11_330 (R27.7, traço em deriva) | restart 102,2 s | 2,243 | — | completa 330 s |
| **K8_T3C11** (candidata K, desde t = 0) | contínua | **1,492** | 493,76 s (blowdown) | 9623 em 572,15 s (reabertura H7 → H4) |

Na trajetória K8 a pressão nunca se aproxima de zero. O mínimo de 1,49 bar ocorre no blowdown, com o riser
esvaziando (M_l no riser ≈ 9 kg), e se recupera no mesmo ciclo. A pressão na base abaixo de P_sep durante o blowdown
é dinâmica: aceleração da coluna e atrito do escoamento rápido. Não é separação de coluna. A ordem de grandeza
(0,5 bar abaixo de P_sep) não foi qualificada contra dado experimental.

### 2.1 Configuração final K_R (q21/q22)

Extremos de pressão em `monitor.csv`, registrados em
[KR_momentum_pressure.txt](../../validation/diagnostics/ss1_mesh_20261123/evidence/r278/resources/KR_momentum_pressure.txt):

| corrida | p mínima na base do riser (bar a) | p mínima na entrada (bar a) | p máxima na base (bar a) |
|---|---|---|---|
| KR_T4C20_N51 | 3,686 | 3,624 | 3,690 |
| KR_T3C02 | 2,849 | 2,781 | 3,057 |
| KR_T4C03_N51 | 3,110 | 3,060 | 3,678 |
| KR_T4C07_N51 / N201 | 3,183 / 3,178 | 3,132 / 3,125 | 3,674 / 3,675 |
| KR_T4C18_N51 | 3,457 | 3,398 | 3,717 |
| KR_T3C12_N51 | 2,285 | 2,238 | 2,993 |
| KR_T3C11 (até 97,02 s) | 2,352 | 2,384 | 2,996 |
| KR_T3C17_N51 (até 284,33 s) | 2,887 | 2,844 | 2,987 |

Nenhuma corrida K_R se aproxima de pressão nula: o mínimo, 2,29 bar a, ocorre no blowdown de T3C12. Com K_R,
T3C11 para em 97 s, antes da janela de 258 s da R27.6, e por isso o estado histórico não é revisitado.
`PRESSURE_ADMISSIBILITY = PASS` nas trajetórias K_R. A causa do estado de 0,095 bar continua não isolada:
`PRESSURE_ANOMALY_ROOT_CAUSE = NOT_PROVEN`.

## 3. Conclusão

- `PRESSURE_0095_BAR = FAILURE_AVOIDED`: não reproduzido na trajetória contínua da candidata. A causa do estado de
  0,095 bar da R27.6 não foi isolada nesta rodada.
- Nenhum piso de pressão foi introduzido (proibido). A admissibilidade é verificada a posteriori: `domain_monitor`
  sem eventos de pressão negativa nas corridas K.
- Para a parada nova de K8 (9623 em 572,15 s na transição do selo H7 para H4 na reabertura da base), ver
  [CRITICAL_FAILURES_9621_9623_9624](CRITICAL_FAILURES_9621_9623_9624.md).
