# R27.3 — STATUS (continuidade entre sessões)

Atualizado: 2026-12-01 (rodada em andamento). Branch `feature/r27-3-conservative-phase-disappearance-junction` (de
`b6b8896`), worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123` (WSL `weg-linux`). **Sem push, sem merge.** Baseline R26
congelada. Resultados brutos em `…/PRIMS-F-ss1-mesh-results-20261123/r273/` (fora do git).

## Commits

| commit | conteúdo |
|---|---|
| `e7d7873` | forma fatorada do fechamento com limite gasoso (`gas_limit_recovery='FACTORED'`), limite de fluxo líquido com Jacobiano exato (`liquid_flux_positivity='BOUND'`), Newton com restrição ativa (`newton_liquid_update='ACTIVE_SET'`), contorno do topo em função do holdup, máscara de ablação, diagnósticos; teste `test_factored_gas_limit` (38 705) |

## Chaves novas (todas opt-in; padrão = caminho R27.2 bit a bit)

`gas_limit_recovery` (DIRECT | FACTORED); `liquid_flux_positivity` += BOUND; `newton_liquid_update` += ACTIVE_SET;
`evanescent_liquid_ablation` (máscara diagnóstica 0–3, só no caminho DIRECT). Ganchos só de escrita:
`PRIMS_NEWTON_TRACE_OUT`, `PRIMS_NEWTON_FAIL_OUT`.

Configuração candidata (topo exposto ao gás): a da R27.2 (`bendiksen_transition='STEP' bendiksen_form='B1984'
bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE' recovery_root_test='BRACKET'
junction_seal_flux_scale='ACOUSTIC' outlet_backflow='GAS_RESERVOIR'`) + `gas_limit_recovery='FACTORED'
liquid_flux_positivity='BOUND' newton_liquid_update='ACTIVE_SET'` (rótulo `GFB` na ablação).

## Achados até aqui

1. **Primeira causa da parada no esvaziamento do topo (PROVEN)**: linha de quantidade de movimento do Jacobiano da
   célula que esvazia com lixo de arredondamento ∝ 1/U₁ (10²⁷ com U₁ = 6·10⁻⁵³; ∞ com U₁ subnormal): gradiente da fonte
   `dul = (A₁ − u_l e₁)/U₁` e resíduo do fechamento derivado em (α, u_l, u_g) com `1 − C0 α` cancelando. O Newton deixa de
   corrigir U₃ (resíduo parado em 2·10⁻¹⁰ > tol 10⁻¹⁰) enquanto a atualização exponencial divide U₁ por e³⁰ por iteração
   (6000) até subnormal (4900). Evidência: `r273/logs/D2.ntrace.csv`, `D1b.nfail.csv`.
2. Com a forma fatorada o Jacobiano é regular; o passo seguinte que falhava era U₁ = 0 exato com direção negativa
   (derivada do limitador ausente; atualização exponencial não trata 0) → `BOUND` + `ACTIVE_SET`.
3. Fixture T4C06 (topo gasoso): parada em +0,6 s → **janela concluída**, 0 kg de líquido entrando pelo topo; o riser fica
   com coluna líquida embaixo, nível livre e gás puro em cima (U₁ ~ 10⁻²² … 0).
4. Depois de P1, o que para as janelas é a **junção com λ₂ ≤ 0** (1621: T3C05 em +6,2 s; T4C01, T3C11 via 3621 nas
   propostas do Newton): a coluna aerada cai mais fundo sem a alimentação de líquido pelo topo.
5. BBN (2010): `Ps` das Tabelas 3–5 é **absoluto** (bar a; nominal 1, 2, 3 bar g); ΔP é a excursão total (pico a pico) da
   pressão na base do riser; caso 2 da Tabela 3: T_exp 85,6 s, ΔP_exp 0,51 bar, T_sim 80,4 s, ΔP_sim 0,22 bar.

## Operação

Scripts de trabalho: `scratchpad/r273/` (build.sh, rerun273.sh, abl273.sh, go1.sh, qreg.sh, ut.sh, d5.sh…); cópias em
`r273/`. Guarda `r273/g3/guard27.sh` (MAXCAP 3), semáforo `slot27b.sh` com `G27=r273/guard`. Argumentos com aspas simples
não atravessam `wsl.exe` a partir do Git Bash: conjuntos de opções ficam dentro dos scripts.

## Pendências (ordem)

1. P1: ablação das quatro peças da R27.2 nas dez janelas (rótulos G0…GFB de `abl273.sh`); BDF2; MUSCL; testes de
   esvaziamento/reaparecimento.
2. P3: junção λ₂ ≤ 0 (derivação + implementação).
3. P2: Jacobiano quádruplo, U₃ célula 64, terceiro caso debug/release, mapas de hiperbolicidade até 5,5 bar a.
4. P4: T3C02 golden e casos desde t = 0; P5: regressão completa, N401, prontidão.
