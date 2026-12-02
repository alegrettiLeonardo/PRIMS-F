# R27.2 — Implementação Fortran do limite gasoso

Commits `357d8c5` (fechamento + contorno) e `abdea30` (restart). Todas as chaves são opt-in; com elas ausentes o código
segue o caminho da R27.1 (verificado bit a bit: referência SS1 de 60 s, conjunto R27 em T3C11 — `REGRESSION_REPORT.md`).

## Catálogo e identificadores

`closure_riser` já ocupa 1–7 e o código usa internamente `CLOSURE_LIQUID = 8`. Em vez de um id novo, as relações entram
no caminho de deriva do `closure_riser = 2` (mesma recuperação, mesmo resíduo genérico `f(α, ρ_l, ρ_g, u_l, u_g)`, mesmo
Jacobiano), com chaves próprias gravadas no contrato do fechamento:

| chave | valores | significado |
|---|---|---|
| `drift_gas_limit` | `NONE` (padrão), `SHI_PROFILE` | limite gasoso sobre a variante de Bendiksen ativa (adaptação de Shi 2005); `drift_gas_limit_b` (padrão 0,3) |
| `drift_relation` | `BENDIKSEN` (padrão), `SHI2005` | Shi et al. (2005) fiel; `shi2005_a, _b, _fv, _a1, _a2, _m0, _n1, _n2, _ku` |
| `restart_closure_change` | `REFUSE` (padrão), `REPLAY` | reinício a partir de estado gerado com outra relação (`RESTART_VARIANT_QUALIFICATION.md`) |

Validações na partida: só com `closure_riser = 2`; `SHI2005` exige as chaves `bendiksen_*` nos padrões; condição (7) de
Shi `B < (2 − A)/A` para o maior `C0` dos ramos ativos; limites dos parâmetros de Shi (1 ≤ A ≤ 1,5, 0 < a1 < a2 < 1 …).

## Arquitetura (sem duplicação)

| peça | onde | o que faz |
|---|---|---|
| `drift_g_si` | `module_closure_law` | `u_g = g(j, α, ρ_l, ρ_g)` da relação ativa e as quatro derivadas parciais exatas; decomposição `g = C_d j + U_d` |
| `bendiksen_family_si` | idem | devolve agora também `dC_d/dj`, `dU_d/dj` e `C0L(θ)` (argumentos opcionais; valores inalterados) |
| `shi2005_g` / `shi_eval` | idem | Shi (2005) em aritmética complexa; derivadas por passo complexo |
| `drift_coefficients_si` | idem | ramo novo quando há extensão: `C_d`, `U_d` dependentes de α e ρ — o resíduo e o caminho rápido da recuperação em `module_find` usam-nos sem alteração (a raiz é em `j` a α, p fixos) |
| `Dlei_fechamento_or_ndim_simp` | idem | `∂f/∂α` ganha `α g_α`; `∂f/∂ρ_l`, `∂f/∂ρ_g` deixam de ser nulos |
| `domain_monitor_step` | `module_simulate_pipe_riser` | `α_c` com a inclinação exata do `g` ativo; sem evento de Froude para SHI2005; `j*` de SHI2005 |

Nada nas equações de conservação, nos fluxos, nas fontes ou na junção foi alterado por estas chaves.

## Testes

`tests/test_gas_limit_closure.f90` (registrado em `scripts/run_unit_tests.py`): 53 069 verificações — padrão inalterado,
tabela de `K_u`, limite líquido (Bendiksen / Harmathy), limite gasoso (α = 1 − 10⁻ᵏ, k = 2…9), velocidade evanescente
limitada e convergente, eq. 7 de Shi, `∂U₃/∂j > 0` em 289 600 estados por configuração, derivadas de `g` e do resíduo
adimensional contra diferenças centrais, recuperação conservativa única até α = 0,9999. Espelho independente:
`SHI_CLOSURE_AUDIT.md` § 4.

## Acrescentado depois, para o esvaziamento do topo (commit seguinte; opções experimentais)

Ver `GAS_RESERVOIR_QUALIFICATION.md` § 4: derivada unilateral do contorno para líquido evanescente, atualização
multiplicativa do líquido no Newton (`newton_liquid_update`), limite de célula doadora do fluxo de líquido
(`liquid_flux_positivity`), forma de gás puro na recuperação quando α não é representável abaixo de 1. Todas guardadas
por chave ou por `drift_extension_active()`.
