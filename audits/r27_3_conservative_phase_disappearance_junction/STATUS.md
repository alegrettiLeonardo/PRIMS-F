# R27.3 — STATUS (continuidade entre sessões)

Atualizado: 2026-12-01. Branch `feature/r27-3-conservative-phase-disappearance-junction` (de `b6b8896`), worktree
`~/Documentos/PRIMS-F-ss1-mesh-20261123` (WSL `weg-linux`). **Sem push, sem merge.** Baseline R26 congelada. Resultados
brutos em `…/PRIMS-F-ss1-mesh-results-20261123/r273/` (fora do git). Campanha dos 41 casos **não iniciada**.

## Commits

| commit | conteúdo |
|---|---|
| `e7d7873` | forma fatorada do fechamento com limite gasoso (`gas_limit_recovery='FACTORED'`), `liquid_flux_positivity='BOUND'`, `newton_liquid_update='ACTIVE_SET'`, contorno do topo em holdup, máscara de ablação, diagnósticos; `test_factored_gas_limit` (38 705) |
| `79a4ca6` | junção: `junction_gas_reversal='MIRROR_SLUG'` (admissibilidade selada por `u_g(U_M) ≥ 0`, transmissão reversa H4R, fechamento `BENDIKSEN_MIRROR`) |
| `2abadc7` | restart em texto para o build quádruplo (`r273_text_restart.py`), STATUS |
| `5cd1396` | limite de célula doadora pela MÉDIA da célula nas faces MUSCL; guarda de *overflow* na atualização exponencial do líquido |
| `cd88a6e` | mapa de hiperbolicidade (`r273_hyp_map.f90`) e figuras (`r273_plots.py`) |
| (último) | documentos da rodada, evidências, MANIFEST, handoff |

Estado final (01/12/2026 ~16:30): rodada **encerrada**; nenhuma corrida ativa; guarda parada (STOP_PREVENTIVE das
13:45 preservado em `r273/guard/`). C: com ~5,4 GB livres por expansão do *pagefile* (30,3 GB) — reiniciar o Windows
antes da próxima rodada. Binário final de referência: `prims_f_r273_n` (= `5cd1396`).

Binários (`…/results…/bin/`): `prims_f_r273_c` = `79a4ca6` (todas as janelas GFB/GFR, T3C02 desde t = 0, regressão
legada); `prims_f_r273_m` = `c` + correção MUSCL; `prims_f_r273_quad` (real128, restart em texto);
`prims_f_r273_c_check_all` (depuração).

## Chaves novas (todas opt-in; padrão = caminho R27.2 bit a bit)

`gas_limit_recovery` (DIRECT | FACTORED); `liquid_flux_positivity` += BOUND; `newton_liquid_update` += ACTIVE_SET;
`evanescent_liquid_ablation` (0–3, só DIRECT); `junction_gas_reversal` (OFF | MIRROR_SLUG). Ganchos só de escrita:
`PRIMS_NEWTON_TRACE_OUT`, `PRIMS_NEWTON_FAIL_OUT`.

Configuração candidata (rótulo **GFR**): `bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM'
bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE' recovery_root_test='BRACKET'
junction_seal_flux_scale='ACOUSTIC' outlet_backflow='GAS_RESERVOIR' gas_limit_recovery='FACTORED'
liquid_flux_positivity='BOUND' newton_liquid_update='ACTIVE_SET' junction_gas_reversal='MIRROR_SLUG'`.

## Resultados principais

1. Causa raiz do desaparecimento do líquido: PROVEN (`LIQUID_DISAPPEARANCE_ROOT_CAUSE.md`).
2. Janelas críticas com topo gasoso: R27.2 0/10 → só P1 (GFB) 6/10 → P1 + junção (GFR) **9/10** (10/11 com T3C06).
   T3C05 para em 9621: falta a configuração H7R (frente + transmissão reversa contra oleoduto estratificado).
3. Células do riser chegam a `U₁ = 0` exato e voltam a encher; 0 kg de líquido pelo topo; balanços ≤ 1e-10 kg.
4. Benchmark `R272_SS1_T3C02_GOLDEN` congelado e reproduzido pela configuração GFR desde t = 0 (T 79,48 s × 79,47 s).
5. Célula 64, coluna U₃: Jacobiano montado confere com a referência quádrupla em 1e-18 relativo (era ruído da
   auditoria em dupla).
6. Mapa de hiperbolicidade 1–5,5 bar a (escalas físicas): 3,24 milhões de estados, nenhum espectro complexo.
7. MUSCL + `BOUND`: falhava (limite escrito com o valor reconstruído da face); corrigido com a média da célula doadora.
8. BBN (2010): `Ps` das tabelas é absoluto; ΔP é excursão total.

## Operação

Scripts de trabalho em `scratchpad/r273/` da sessão; cópias em `r273/` (abl273.sh, p4.sh, qreg.sh, dbgrel.sh,
slot27b.sh, quad/quadrun.sh). Guarda `r273/g3/guard27.sh` (`MAXCAP=4 COMMIT_MARGIN_MB=3072`): a memória comprometida do
Windows ficou a ~4 GB do limite durante a rodada (processos do Windows, não as corridas) e pausou os lançamentos com a
margem padrão de 6 GB. Armadilhas: argumentos com aspas e `$VAR` não atravessam `wsl.exe -- bash -c` a partir do Git
Bash (usar sempre arquivo de script); um arquivo `nt.py` no diretório de scripts quebra `import pathlib`; lançamentos
`setsid nohup … &` precisam de um `sleep` antes de o script terminar.

## Pendências (próxima rodada)

1. Estratégia C: células de golfada com gás (`BENDIKSEN_MIRROR`) entre a frente e a junção + configuração H7R (T3C05).
2. Teste unitário da configuração 9 (reversa) e da restrição ativa do Newton.
3. Verificação quádrupla das derivadas novas (converter um restart formato 4 das janelas com `r273_text_restart.py`).
4. Simetrizar o lado do gás (R18): `ACTIVE_SET` em `U₂ = 0`, limite MUSCL do gás pela média da célula.
5. Casos de verificação de Evje & Fjelde (transição líquido ↔ bifásico).
6. Geometria do separador da bancada (Wordsworth/CALtec CR 6820): não localizada.
