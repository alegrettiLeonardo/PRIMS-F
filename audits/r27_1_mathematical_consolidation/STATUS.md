# R27.1 — STATUS (continuidade entre sessões)

Atualizado: 2026-11-30, rodada **concluída**. Branch isolada `feature/r27-1-mathematical-consolidation` no worktree
`~/Documentos/PRIMS-F-ss1-mesh-20261123` (WSL `weg-linux`). **Sem push, sem merge.** Baseline R26 dos 41 casos, commit
`c0344b1` e anteriores intocados. Campanha de 41 casos **não** iniciada. Nenhuma fila em execução.

Estado final e respostas: `EXECUTIVE_SUMMARY.md`.

```
BENDIKSEN_ORIGINAL_AUDIT = PASS
CLOSURE_VARIANTS = PARTIAL
CONTINUOUS_TRANSITION = PARTIAL
HYPERBOLICITY = PARTIAL
MONOPHASIC_LIMITS = PARTIAL
JUNCTION = PARTIAL
TOP_BOUNDARY = FAIL
SS1_READINESS = NOT_READY
SS2_READINESS = NOT_READY
SS3_READINESS = NOT_READY
REGRESSION_GATE = PASS
CATENARY_V1_RC = NO_GO
PUSH = NOT_PERFORMED
MERGE = NOT_PERFORMED
```

## Onde está cada coisa

| item | local |
|---|---|
| código das variantes (opt-in) | commit `df07ecc`: `scr/module_closure_law.f90`, `scr/main.f90`, `scr/module_simulate_pipe_riser.f90`, `tests/test_bendiksen_variants.f90`, `scripts/run_unit_tests.py` |
| documentos | este diretório (11 entregáveis + `REFERENCES.md`) |
| evidência versionada | `evidence/` (scripts, CSV, JSON dos replays, logs de regressão e das filas); `MANIFEST_SHA256.txt` |
| resultados brutos (fora do git) | `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r271/` (`runs/` com 148 corridas `AB_*`/`TB_*` e as `VQ_*`, `maps/*.npz`, `logs/`, `final_r271/`) |
| binário das corridas | `…/results…/bin/prims_f_r271b` = `prims_f_r271_final` (SHA-256 `a4aef6a1…1697`, de `git archive HEAD`) |
| outros binários | `prims_f_r271_final_check_all` (depuração), `prims_f_r271_initA/_initB` |
| backup | `artifacts/primsf-r27-20261130/backup/` do repositório de artefatos (bundle novo da R27.1; ver o manifesto de lá) |

## Chaves novas (todas opt-in; ausentes = comportamento da R27)

`bendiksen_form` (`BBN` | `BBN_SIN2` | `B1984`), `bendiksen_blend` (`LEGACY` | `WLINEAR` | `SMOOTH` | `VBHERM`),
`bendiksen_interval` (`B1984` | `FIXED` + `bendiksen_fr_lo/hi`), `bendiksen_downflow` (`ABS` | `B1984`),
`bendiksen_b1984_c0h/c0v/v0h/v0v/c0_down`. Configuração mais robusta nos fixtures (não qualificada):
`bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984'
recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'`.

## Como reproduzir

Scripts em `evidence/scripts/` (cópias dos usados; caminhos de `~/Documentos/...-results-20261123/r271`):

| script | o que faz |
|---|---|
| `hyp_sym.py`, `hyp_map.py`, `r271_closure.py` | derivação simbólica; mapas; espelho Python do fechamento |
| `bk84_fit.py` | comparação com a Tabela 1 de Bendiksen |
| `replay8011.py` | replay independente de um `checkpoint.dat` |
| `mono_lim.py`, `mono_loc.py` | intervalo de transição por ângulo; limite de gás candidato |
| `jstar.py` | `j*` por variante |
| `outlet_ledger.py`, `r26_ledger.py` | líquido/gás que entram pelo topo |
| `abl.sh`, `abl2.sh`, `abl3.sh`, `abl4.sh` | filas da ablação e do topo (pulam corridas que já têm `run_status.txt`) |
| `vq3.sh`, `vq4.sh` | restart no meio da corrida e init A/B com variantes (`vq.sh`, `vq2.sh`: formas anuladas, mantidas) |
| `mk_ablation_csv.py` | gera `CLOSURE_ABLATION.csv` a partir de `runs/` |
| `final271.sh` | regressão completa |

Operação: sempre por arquivo de script (variáveis em `bash -c` inline se perdem via `wsl.exe`); semáforo
`slot27b.sh` com `G27=$Q/guard`; a guarda limitou a 2 corridas simultâneas nesta rodada (22 GB livres em C:).

## Próximos passos, por ordem de dependência

1. **Dado**: geometria e inventário do topo da bancada (separador, trecho horizontal, nível de líquido).
2. **Decisão de modelo**: limite de gás do fechamento (`α C0 → 1`); se aprovado, implementar como opção experimental
   (`MONOPHASIC_LIMITS.md` § 4), com redução da deriva independente de `C0` para ser compatível com a regra descendente.
3. Contorno do topo conservativo (célula de gás de Masella ou domínio estendido) + troca contínua em `λ₂ = 0`.
4. Configuração H9 da junção (gás para o oleoduto).
5. Variantes em corrida própria desde `t = 0`; diagnóstico do 3623 de `B1984/SMOOTH`; chaves do fechamento na
   assinatura do restart; deriva de inclinação negativa na regra descendente.
6. Só então: campanha, convergência, validação.

## Não feito nesta rodada (declarado)

- Jacobiano em precisão quádrupla com as variantes; coluna `U₃` da célula 64 (`NOT_RUN` desde a R27: não há conversor
  do restart real64 para o binário quádruplo).
- Implementação Fortran do limite de gás (variante 5); alternativas do topo; H9.
- Corridas desde `t = 0` com variantes; campanha dos 41 casos; mapas em outras pressões; figuras.
- Explicação da divergência depuração × release com as variantes.
