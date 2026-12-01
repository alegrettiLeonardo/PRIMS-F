# R27.3 — Prontidão para a campanha dos 41 casos

READY significaria apto para a campanha definitiva de qualificação (não validação experimental concluída).

| requisito | estado | evidência |
|---|---|---|
| desaparecimento/reaparecimento do líquido sem parada | atendido nas janelas (10/11) | `CRITICAL_WINDOWS_ABLATION.csv` |
| junção com λ₂ ≤ 0 | **não atendido**: configuração H7R ausente (T3C05 em janela; T3C11 desde t = 0 em 102 s) | `JUNCTION_LAMBDA2_NONPOSITIVE.md` §5 |
| SS1 de referência preservado | atendido | `R272_SS1_GOLDEN_BENCHMARK.md` |
| SS2 reproduzido desde t = 0 | **não**: T4C06 INDETERMINATE | `SS1_SS2_SS3_COMPARISON.csv` |
| SS3 reproduzido desde t = 0 | **não**: T3C11 parada; T3C12, T4C01 NOT_RUN | idem |
| convergência espacial | NOT_RUN | `CONVERGENCE_STUDY.md` |
| custo | T4C06 com topo gasoso: 22 s de CPU por s simulado (600 s → 3,7 h); 41 casos × 3600 s seriam inviáveis sem otimização | `N401_PERFORMANCE.md` |
| ambiente | C: no piso (5,4 GB livres) por expansão do *pagefile*; exige reinício do Windows antes de qualquer campanha | `REGRESSION_REPORT.md` §4 |

`CAMPAIGN_41_CASES = BLOCKED`. A campanha não foi iniciada.

Ordem mínima para desbloquear: (1) H7R + células de golfada aeradas (estratégia C) com teste unitário;
(2) T3C05/T3C11 e as três classes desde t = 0 até `t_cap`; (3) N101 e Δt/4 do T3C02; (4) Jacobiano implícito da face
reversa (custo); (5) espaço em disco restabelecido.
