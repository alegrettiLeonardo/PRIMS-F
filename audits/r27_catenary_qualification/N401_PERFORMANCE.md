# Desempenho N401 (P3.6) — perfilamento antes de otimizar

## Execução

Binário `prims_f_r27_prof` = fontes da R27 com `-O2 -pg` (mesmo nível de otimização do release; sem `-ffast-math`);
decks da convergência R26 (BDF2/MUSCL, caso 2): N101 Δt 0,03125 por 10 s e N401 por 2 s, a partir de t = 0; tempo e
pico de memória por `/usr/bin/time -v`; perfil plano por `gprof`. Evidência: `r27/p3prof/` (copiada para `evidence/`).

| Malha | t simulado | passos aceitos | iterações de Newton | CPU | CPU na face da junção (temporizador do solver) | parede | pico de RSS |
|---|---|---|---|---|---|---|---|
| N101 | 10 s | 347 | 2 248 | 128,6 s | 109,6 s (85 %) | 3 min 01 s | 18,9 MB |
| N401 | 2 s | 310 | 3 160 | 356,1 s | 228,1 s (64 %) | 6 min 01 s | 19,1 MB |

Extrapolação N401: ≈ 178 s de CPU por segundo simulado ⇒ ≈ 32 h para 650 s (a R26 estimou 37 h a partir de 9,25 s
simulados). **A memória não limita** (19 MB); o limite é CPU.

## Onde está o tempo

- O gprof amostrou só 18,3 s (N101) e 61,7 s (N401) do código do executável; o restante (~110 s e ~295 s) está em
  bibliotecas compartilhadas não instrumentadas. A principal é o **LAPACK `dgeev`**, chamado por `dgeev_3x3`
  (`scr/module_lapack_small.f90:47`) para cada autoestrutura 3×3: **37,4 milhões de chamadas** em 10 s simulados (N101) e
  **76,3 milhões** em 2 s simulados (N401). O `dgeev` geral faz balanceamento, Hessenberg, QR e consulta de memória de
  trabalho para cada matriz 3×3.
- Chamadores: a face da junção (`t1_eig` na curva cinemática RK4 de 16 passos, Newton interno com jacobiano por
  diferenças e jacobiano implícito por estênceis), a matriz de Roe/dissipação defasada e o MUSCL.
- No código instrumentado: avaliações de fechamento e atrito (`lei_fechamento_or_ndim_simp` 840 milhões de chamadas,
  `alpha2gamma` 701 milhões, `calcular_fatrito` 1,13 bilhão em N401), principalmente via `point_state` →
  `muscl_slope` → `effective_closures` → `admissibility_margin` (verificação de admissibilidade dos estados reconstruídos).

## Candidatos de otimização (não implementados)

| Candidato | Ganho esperado | Equivalência numérica | Decisão R27 |
|---|---|---|---|
| memória de autoestruturas por bits exatos da matriz (cache dentro de uma solução de face) | depende da taxa de repetição (não medida) | **bit a bit** por construção | não implementado (sem medição da taxa de acerto) |
| solver 3×3 especializado (polinômio característico + vetores por cofatores) no lugar do `dgeev` | provável redução grande do custo dominante | **não** bit a bit; exige qualificação (a linha de gás estruturada `eigen_gas_row` foi introduzida justamente por arredondamento do LAPACK com U₂ ~ 10⁻³⁹) | não implementado: requer qualificação própria |
| memória das verificações de admissibilidade MUSCL por estado reconstruído | moderado | bit a bit | não implementado |
| paralelismo por face (OpenMP já ligado no build) | até ~3× em 4 núcleos | reduções não associativas mudam a ordem de soma | não implementado |

Nenhuma otimização foi aplicada: a regra da rodada exige preservar a equivalência numérica e o comportamento físico, e
cada candidato acima precisa de um teste de equivalência próprio. **P3.6 = PARTIAL** (perfilamento concluído, otimização
NOT_RUN).
