# R27.4 — Jacobiano em precisão quádrupla: estado e escalonamento

## 1. Coluna U₃ da célula 64 (R27.3, preservada; não repetida)

Norma usada no valor 1,1e-18 (`audits/r27_3_…/evidence/quad_jacobian/jacq_h1e-12.csv`, colunas da auditoria
`PRIMS_JAC_AUDIT_OUT`): para a coluna `k` da célula `i`,

    max_relative_difference = max_m |J_asm(m, k) − J_fd(m, k)| / max_m |J_asm(m, k)|

(máximo sobre as linhas `m` do bloco tridiagonal que contém a coluna; 4,6e-16 / 4,08e2 = 1,13e-18), com
`J_fd` por diferenças centrais em binary128 e passo relativo `h = 1e-12·|U_k|`, no **estado adimensional** do solver
(escalas ω_P, ω_ρ, ω_u). `reference_error_estimate` = diferença entre os passos h e 2h. Nenhuma reescala por linha.

## 2. Caminhos novos (P3.6)

| caminho | verificação desta rodada | status |
|---|---|---|
| FACTORED (recuperação, velocidades, fluxos) | contra real128 em 480 estados, `e` até 0 (`FACTORED_QUAD_AUDIT.md`) | PASS (valores) |
| derivadas FACTORED (`drift_q_si`, `factored_jacobian`) | teste unitário em dupla (R27.3: contra diferenças e passo complexo) | PARTIAL (sem real128) |
| BOUND | Jacobiano de ramo (`±β`), derivação em `BOUND_ACTIVE_SET_QUALIFICATION.md`; diferenças centrais através da ativação **não** são referência válida | PARTIAL |
| ACTIVE_SET | não altera o Jacobiano (só o iterado) | NOT_APPLICABLE |
| H4R, H7R | Jacobiano da face por diferenças centrais da solução completa (aproximado por construção, como H4/H7 com mapas elementares numéricos ~1e-4 relativo na R27.3) | PARTIAL |
| MUSCL com BOUND | linha `±β` só na célula doadora (`5cd1396`) | PARTIAL |
| contorno superior, limites monofásicos | herdado (R27.2/R27.3) | — |
| Jacobiano global com H7R ativo, em real128 | **NOT_RUN**: exige um restart de formato 4 de um estado com H7R convertido por `r273_text_restart.py` e um build real128 completo; o build quádruplo do simulador não foi refeito nesta rodada (espaço em disco) | NOT_RUN |

`GLOBAL_JACOBIAN_QUAD = PARTIAL`.
