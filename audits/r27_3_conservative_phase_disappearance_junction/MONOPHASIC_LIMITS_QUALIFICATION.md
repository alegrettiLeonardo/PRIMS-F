# R27.3 — Qualificação dos limites monofásicos

Os valores de holdup abaixo são **pontos de teste**, não pisos: nenhum valor mínimo é imposto ao estado.

## 1. Estado de gás puro e vizinhança (`tests/test_factored_gas_limit.f90`, 38 705 verificações, PASS)

Três configurações (`B1984_VBHERM_DOWN+SHI_PROF`, `B1984_SMOOTH_DOWN+SHI_PROF`, `SHI2005`), quatro inclinações
(2,334°, 30°, 45°, 76,3°), nove `j` (−2 … 4,5 m/s).

| verificação | pontos de holdup `e` | critério | resultado |
|---|---|---|---|
| identidade `eQ = g − j` com a relação direta | 0,9 … 1e-14 | ≤ 1e-13 relativo | PASS |
| `Q`, `∂Q/∂j`, `∂Q/∂e`, `∂Q/∂ρ` finitos e contínuos em `e → 0` | 1e-2, 1e-3, 1e-4, 1e-6, 1e-8, 1e-10, 1e-12, 1e-14, **0** | derivadas contra diferenças | PASS |
| recuperação primitiva | 0,5 … 1e-14, 1e-30, 1e-300, subnormal (2,3e-308), **0** | `|H| ≤ 8ε·escala`; `u_g = j`, `u_l = j − Q(j,0)` em `e = 0` | PASS |
| FACTORED = DIRECT onde o caminho direto é resolúvel | `e ≥ 1e-10` | `e|Δu_l|/escala` ≤ 1,6e-14 / 2,8e-14 / 5,1e-16 | PASS |
| Jacobiano do fluxo e gradientes de velocidade limitados | 0,3, 1e-3, 1e-6, 1e-10, 1e-14, 1e-300, **0** | todos os elementos < 1e12; contra diferenças | PASS |
| linha 1 de `∂F/∂U` em `e = 0` | 0 | `(u_l, 0, 0)` | PASS |

Ressalva sobre o teste: sua adimensionalização é consistente mas arbitrária (acústica mais lenta do que a física); ele
qualifica a álgebra. O espectro com as escalas do solver está no mapa de `QUAD_JACOBIAN_QUALIFICATION.md` §3: nos
3,24 milhões de estados (incluindo 13 032 por pressão com `e ≤ 1e-3` e `e = 0`), espectro real e distinto; separação
mínima com `e ≤ 1e-3`: 45,8 m/s (1 bar a) a 157 m/s (5,5 bar a).

## 2. No solver (janelas com topo gasoso)

Estados de gás puro **exatos** (`U₁ = 0`) ocorrem e persistem em 14–21 células do riser por janela, e as células voltam
a encher (`PHASE_REAPPEARANCE_QUALIFICATION.md`). Nenhuma recusa de espectro complexo (status 11) nem de recuperação
nas corridas concluídas.

## 3. Líquido puro (`α = 0`)

Inalterado nesta rodada: ramo exato `U₂ = 0` de `compute_primitive_variables` e célula `CLOSURE_LIQUID` atrás da frente
(R17/R18). O fechamento espelhado (`BENDIKSEN_MIRROR`) não usa o ramo legado `U₂ = 0`: é tratado pela forma fatorada
(`e = 1`, `W = 0`).

## 4. Contorno do topo

`kinematic_reservoir_q` escreve o reservatório cinemático na variável holdup: fluxo de líquido `φ(e) = e u_l`; do lado
do gás o máximo de `φ` em `[0, e_c]`. Com reservatório de gás e célula de gás puro o fluxo de líquido na face é 0
exato (antes: resíduo ~1e-16 de `1 − α`). Evidência: `top_liquid_inflow_kg = 0` em todas as janelas e nas corridas
desde t = 0.

## 5. Status

`MONOPHASIC_GAS_EXACT = PASS`. `MONOPHASIC_LIQUID_EXACT` = inalterado (PASS herdado, não reexaminado).
Pendências: ponto `e = 0` com MUSCL e BDF2 (ver `MUSCL_POSITIVITY.md`, `BE_BDF2_POSITIVITY.md`).
