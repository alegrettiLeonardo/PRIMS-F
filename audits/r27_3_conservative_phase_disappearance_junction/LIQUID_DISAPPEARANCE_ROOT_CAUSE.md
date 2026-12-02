# R27.3 — Causa raiz das paradas no desaparecimento da fase líquida

Ponto de partida (R27.2): com o topo do riser exposto ao gás (`outlet_backflow='GAS_RESERVOIR'`), 0/10 janelas críticas
concluíam; todas paravam quando a célula do topo esvaziava de líquido (6000 `NEWTON_GLOBALIZATION_FAILURE`, 4900, 3090).

## Cadeia causal (PROVEN)

Fixture `T4C06` (família B, reinício no último estado aceito da R26, replay constitucional declarado), rastreio do
Newton por `PRIMS_NEWTON_TRACE_OUT` e despejo da falha por `PRIMS_NEWTON_FAIL_OUT` (ganchos só de escrita):

| # | fato medido | evidência |
|---|---|---|
| 1 | Na célula do topo, `U₁` cai de 1e-5 para 6e-53 em ~10 iterações aceitas (atualização exponencial divide `U₁` por até e³⁰ por iteração). | `r273/logs/D2.ntrace.csv` |
| 2 | A linha de quantidade de movimento do Jacobiano dessa célula tem `B₃₃` = 1e27 com `U₁` = 6e-53 e `inf` com `U₁` subnormal. | `r273/logs/D1b.nfail.csv` |
| 3 | Origem do termo: gradiente da fonte `du_l = (A₁ − u_l e₁)/U₁` em `point_state`, e o fechamento derivado em `(α, u_l, u_g)` com `1 − C₀α` cancelando (determinante da recuperação e `vdet` de `DFduj`). O numerador é ruído de arredondamento O(1e-16); o quociente cresce como `1/U₁`. | leitura do código + valores do despejo |
| 4 | Com a linha contaminada, o Newton deixa de corrigir `U₃` da célula: o resíduo de quantidade de movimento estaciona em ~2e-10 > tolerância 1e-10 → 6000. | traço: norma constante por 30+ iterações |
| 5 | Persistindo, `U₁` chega a subnormal → `inf` no Jacobiano → 4900. | despejo |
| 6 | Independente de 1–5: a face de saída usava `1 − α` como holdup (resíduo ~1e-16), produzindo entrada de líquido em nível de arredondamento que não depende de `U₁`. | `module_boundary_conditions.f90` antes de `e7d7873` |

Teste discriminante: mesma janela, mesmo estado inicial, só trocando a forma do fechamento
(`gas_limit_recovery='FACTORED'`): a linha do Jacobiano fica O(1) para qualquer `U₁ ≥ 0` e a falha 6000/4900 em +0,6 s
desaparece. Com isso apareceu a segunda causa:

| # | fato | correção |
|---|---|---|
| 7 | `U₁ = 0` exato com direção de Newton negativa: a atualização exponencial não trata zero, e o limitador `LIMITED` da R27.2 não tinha Jacobiano (derivada ausente quando ativo). | `liquid_flux_positivity='BOUND'` (limite de célula doadora `F₁ ∈ [−βU₁ᴿ, βU₁ᴸ]` com Jacobiano exato) + `newton_liquid_update='ACTIVE_SET'` (célula em `U₁ = 0` com direção negativa permanece no limite; contador `newton_liquid_zero_bound_holds`). |

## Classificação pedida (A–H) das dez janelas — primeira falha com o caminho da R27.2 (rótulo G0)

Ver `CRITICAL_WINDOWS_ABLATION.csv` (colunas `G0_*`): último estado aceito, tempo, status, motivo. Em todas a primeira
falha é da classe **Jacobiano/recuperação com fase evanescente** (itens 1–6), não de contorno nem de junção. As falhas
de junção só aparecem depois de removida esta causa (rótulo GFB) — ver `JUNCTION_LAMBDA2_NONPOSITIVE.md`.

## O que NÃO foi feito (e por quê)

* Nenhum piso de massa, nenhum *clipping*: `U₁` chega a 0 exato e volta a crescer por fluxo (ver
  `PHASE_REAPPEARANCE_QUALIFICATION.md`).
* Nenhuma tolerância relaxada: `tol_res` continua 1e-10.
* Nenhuma dissipação adicionada: o limite de célula doadora só atua quando o fluxo de Roe retiraria mais líquido do que
  a célula doadora contém no passo (é a condição de positividade do esquema implícito *upwind*, ver
  `BE_BDF2_POSITIVITY.md`).

## Status

`LIQUID_DISAPPEARANCE_CAUSE = PROVEN`. Correção qualificada nas janelas: 6/10 concluem só com P1 (GFB); as 4 restantes
param na junção (causa distinta).
