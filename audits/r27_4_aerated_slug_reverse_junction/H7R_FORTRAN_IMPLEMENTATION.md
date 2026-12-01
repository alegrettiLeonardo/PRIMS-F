# R27.4 — Implementação Fortran de H7R e da robustez de H4

Arquivo: `scr/module_simulate_pipe_riser.f90` (procedimentos contidos no simulador, mesmo padrão de H4/H7/H4R);
`scr/main.f90` (validação da chave). Chave: `junction_gas_reversal='MIRROR_H7R'` = tudo de `'MIRROR_SLUG'` (R27.3)
**mais** H7R e a robustez de H4 abaixo. Padrão `'OFF'` e `'MIRROR_SLUG'` inalterados (exceto a restrição do critério
selado a `SHI_PROFILE`, ver `SEALED_FACE_CRITERION.md`).

## Procedimentos novos

| procedimento | papel | reutiliza |
|---|---|---|
| `t1s_h7r` | entrada a partir do ramo H7 recusado só pelo lado do riser (`u_g(U_M) < 0`); partida, admissibilidade, fluxo, diagnóstico, Jacobiano da face | `t1_flux`, `t1_eig`, `junction_seal_*` |
| `h7r_res` | resíduo de seis componentes (três RH da frente, três continuidades da junção) com escalas por componente | `t1s_curvep` (onda 1 do oleoduto, onda 3 do riser), `t1_flux` com `BENDIKSEN_MIRROR` |
| `h7r_solve` | Newton amortecido de seis incógnitas, Jacobiano por diferenças, parada em 1e-13 ou estagnação abaixo de `junction_seal_face_tol` | `small_gauss` |
| `small_gauss` | solução densa n ≤ 6 com pivoteamento parcial | — |
| `h4_full_res`, `h4_full_solve` | Newton do sistema H4 completo `(p_L*, z, p_M)` dentro do intervalo de Illinois | `t1s_res(4,…)` |

Mudanças em código existente (todas sob `h7r_on`):
* ramo H7 de `t1s_face`: antes do teste que devolve 1621, desvio para `t1s_h7r` quando a ponte é admissível do lado do
  oleoduto (`λ₁(U_L1) < 0`, `λ₂(U_L1) > s`), `λ₃(U_M) > 0` e `u_g(U_M) < 0`;
* iteração de Illinois de H4: quando o problema interno estaciona no ponto proposto, novos pontos interiores do
  intervalo (1/4, 3/4, 1/8, 7/8) e, se ainda falhar, o Newton completo; a raiz continua aceita só se
  `|g| ≤ junction_seal_face_tol` num ponto resolvido (bloco `650` sem alteração).

Contadores em `run_status.txt`: `junction_h7r_tries_solutions_fail_solve_eig_wave_lambda2pos`,
`junction_h4_illinois_retries_and_full_solves`.

## Jacobiano da face H7R

Diferenças centrais da solução completa em relação aos seis estados vizinhos (degrau unilateral de segunda ordem para
uma massa de gás junto de zero), partindo das incógnitas convergidas — mesmo esquema de H4R. Custo: até 12 soluções
H7R por avaliação do Jacobiano. Não há forma analítica (função implícita) nesta rodada.

## Configuração registrada

`info(1) = 10` (H7R). A formação da frente rastreada (`front_update`) continua ligada só à configuração 7 (H7): com H7R
a região aerada **não** vira célula líquida; o fluxo `F(U_A)` entra na última célula do oleoduto, que mantém o
fechamento estratificado (ver `AERATED_SLUG_ARCHITECTURE_DECISION.md`).

## Resultados de qualificação

| teste | resultado |
|---|---|
| janela T3C05 (R26 → +30 s), topo gasoso | **concluída**; 289 tentativas, 283 soluções (98 %), 6 falhas do Newton absorvidas por rejeição de passo; 0 falhas de autoestrutura ou de configuração; `λ₂(U_A) > 0` em 0 soluções |
| janelas onde H7R não é visitada | contadores 0 (T4C06, T4C05); identidade bit a bit com R27.3: ver `REGRESSION_REPORT.md` |
| T3C11 desde t = 0 | 339 soluções H7R sem falha até 102,165 s; parada seguinte em H4 (comutador C⁰ do fechamento estratificado; `H7R_ROOT_CAUSE.md` §3) — a robustez de H4 adicionada não a resolve (14 retentativas, Newton completo estaciona) |

Fixtures determinísticos (P1.5): os estados de entrada da face nos instantes críticos estão nos `restart.dat` de
`r273/runs/X_T3C05_GFB` e `r274/runs/Z_T3C11_H`; os vetores `x`, `y` exatos estão em `H7R_ROOT_CAUSE.md` (via
depuração). Um teste unitário isolado da configuração 10 não existe (os procedimentos são contidos no simulador e
dependem do estado do objeto): `NOT_RUN`.

`H7R_IMPLEMENTATION = PASS` (janelas); `H7R_WAVE_CURVES = PARTIAL` (admissibilidade verificada em cada solução;
existência/unicidade sem prova); `H7R_CONSERVATION = PASS` (fluxo único por face; balanços ≤ 1e-11 kg).
