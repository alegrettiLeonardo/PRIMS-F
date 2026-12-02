# R27.2 — STATUS (continuidade entre sessões)

Atualizado: 2026-11-30, rodada **concluída**. Branch `feature/r27-2-boundary-phase-limit-consolidation` (de `9bbcc56`),
worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123` (WSL `weg-linux`). **Sem push, sem merge.** Baseline R26 congelada
(os cinco casos com retorno pelo topo só anotados em `R26_TOP_BOUNDARY_ANNOTATION.csv`). Nenhuma fila em execução.
Estado final e vereditos: `EXECUTIVE_SUMMARY.md`.

## Commits

| commit | conteúdo |
|---|---|
| `357d8c5` | limite gasoso (`drift_gas_limit='SHI_PROFILE'`, `drift_relation='SHI2005'`) e contorno cinemático (`outlet_backflow='GAS_RESERVOIR'/'LIQUID_RESERVOIR'`); 2 testes |
| `abdea30` | registro do fechamento no restart (formato 4) e `restart_closure_change='REPLAY'` |
| `3b9d23d` | líquido evanescente no topo (opt-in, parcial): derivada unilateral do contorno, α de quase-gás puro, `newton_liquid_update`, `liquid_flux_positivity` |
| `78617a2` | correção dos dois testes (rótulos com variável não atribuída sob `-finit-real=snan`) |
| (docs) | este diretório e o handoff |

## Chaves novas (todas opt-in)

`drift_gas_limit` (NONE | SHI_PROFILE) + `drift_gas_limit_b`; `drift_relation` (BENDIKSEN | SHI2005) + `shi2005_*`;
`outlet_backflow` += GAS_RESERVOIR | LIQUID_RESERVOIR (+ `outlet_liquid_head_m`); `restart_closure_change`
(REFUSE | REPLAY); `newton_liquid_update` (LINEAR | EXPONENTIAL); `liquid_flux_positivity` (OFF | LIMITED).

Configuração usada nas corridas desde t = 0: `bendiksen_transition='STEP' bendiksen_form='B1984'
bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE' recovery_root_test='BRACKET'
junction_seal_flux_scale='ACOUSTIC' outlet_backflow='GAS_RESERVOIR'|'LIQUID_RESERVOIR'`.

## Onde está cada coisa

| item | local |
|---|---|
| binário final | `…/results…/bin/prims_f_r272_final` = `prims_f_r272b` (SHA-256 `47c2372b…`) |
| resultados brutos (fora do git) | `…/results…/r272/` (`runs/` X_*, Y_*, Z_*, RS_*, H_*, QR_*, DBG*; `py/`, `e8011/`, `p5/`, `final_r272/`, `logs/`) |
| evidência versionada | `evidence/` (scripts, mapas, tabela do fechamento, replays 8011, regressão, logs, classificação P5) |

## Operação

Sempre por arquivo de script (variáveis em `bash -c` inline se perdem via `wsl.exe`; heredocs com aspas aninhadas falham —
gravar com a ferramenta de arquivo). Guarda `r272/g2/guard27.sh` (`MAXCAP`, `COMMIT_MARGIN_MB`); semáforo `slot27b.sh`.
C: oscilou entre 8,7 e 21 GB livres pelo pagefile do Windows (fora da rodada).

## Próximos passos

1. Desaparecimento da fase líquida numa célula (gás puro no Jacobiano e na matriz de Roe de caminho; Jacobiano do
   limitador de líquido) — sobre `3b9d23d`. Fixture de teste: `X_T4C06_C110S` (+0,59 s) e `DBG9`.
2. Geometria do separador da bancada (CALtec CR 6820) para escolher entre conexão exposta e submersa.
3. Configuração H9 da junção (fechamento de bolhas no oleoduto + segunda frente).
4. Jacobiano quádruplo com as relações novas; coluna U₃ da célula 64.
5. Só então: campanha, convergência, validação.
