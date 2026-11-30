# R27.2 — Desempenho

Profiling de N401 **não executado** nesta rodada (o tempo foi para o bloqueio do esvaziamento do topo). O gargalo
comprovado continua o da R27 (`audits/r27_catenary_qualification/N401_PERFORMANCE.md`): a face da junção (T1) domina o
custo em N51.

## Custo das opções novas (medido)

| item | medida |
|---|---|
| `drift_g_si` com `SHI_PROFILE` | analítico, poucas operações a mais que a família de Bendiksen |
| `drift_g_si` com `SHI2005` | 5 avaliações em aritmética complexa por chamada (valor + 4 derivadas por passo complexo) |
| contorno cinemático | 49 amostras de `f` + seção áurea (≤ 200 avaliações) só quando o candidato não é extremal; 0 substituições na referência SS1 |
| referência SS1 desde t = 0, 900 s (`Z_T3C02_SL`) | ver `run_status.txt` (`cpu_seconds`) — comparável à R26 (1 s de CPU por s simulado, N51) |
| janelas da ablação (20–30 s) | 0,5–2 min de parede por corrida |

Nenhuma otimização foi feita; nenhuma flag de precisão foi alterada. Candidatos (não implementados): avaliar `f(α)` do
contorno só quando `u_l < 0` ou `λ₂ ≤ 0` no candidato; trocar o passo complexo de SHI2005 por derivadas analíticas.
