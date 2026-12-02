# R27.4 — STATUS (continuidade entre sessões)

Atualizado: 2026-12-01. Branch `feature/r27-4-aerated-slug-reverse-junction` (de `8b476c4`), worktree
`~/Documentos/PRIMS-F-ss1-mesh-20261123` (WSL `weg-linux`). **Sem push, sem merge.** Baseline R26 e baseline R27.3
congeladas (`R273_BASELINE_MANIFEST.md`). Resultados brutos em `…/PRIMS-F-ss1-mesh-results-20261123/r274/`.

## Ambiente (limitante)

Windows **não reiniciado** desde 18/11; C: 5,68 GiB livres (piso 5 GiB); *pagefile* 29,7 GB. Rodada executada com
corridas curtas, ≤ 3 simultâneas, lançadores que recusam iniciar abaixo de 5500 MiB. `STORAGE_CAPACITY = FAIL`.

## Commits

| commit | conteúdo |
|---|---|
| `a79869d` | H7R (configuração 10), robustez de H4 (retentativas + Newton completo), critério selado restrito a `SHI_PROFILE`, guarda de *overflow* na atualização exponencial do gás; chave `junction_gas_reversal='MIRROR_H7R'` |
| `95cef32` | diagnósticos: concavidade do fluxo de gás; FACTORED/DIRECT contra real128 |
| (último) | documentos, evidências, MANIFEST, handoff |

Binários: `prims_f_r274_a` (H7R, janelas GFH), `_c` (+ robustez H4), `_d` (final = `a79869d`), `_dchk` (check_all).

## Gates

| gate | estado |
|---|---|
| G0 | PASS parcial: backups íntegros, baseline e critérios congelados; ambiente insuficiente para corridas longas |
| G1 | **H7R implementada; 10/10 janelas** (11/11); H4R auditada (espelho = invariância por reflexão); critério selado derivado e corrigido para `SHI2005`; T3C11 passa 102,06 s e para em 102,165 s por outra causa |
| G2 | estratégia C **não necessária** (`NOT_PROVEN`): T3C05 resolvido por H7R; falha remanescente é do fechamento estratificado |
| G3 | FACTORED aprovado em real128; BOUND/ACTIVE_SET demonstrados; Jacobiano global real128 dos caminhos novos NOT_RUN |
| G4 | T3C02 desde t = 0 com a configuração final (ver `SS1_SS2_SS3_COMPARISON.csv`); SS2/SS3 não demonstrados; convergência NOT_RUN |
| G5 | custo da junção medido nas janelas; sem otimização; N401 NOT_RUN |
| G6 | regressões (ver `REGRESSION_REPORT.md`); campanha BLOCKED |

## Documentos consolidados

`STRATEGY_C_FORMULATION` e `TOPOLOGY_TRANSITION_QUALIFICATION` estão em `AERATED_SLUG_ARCHITECTURE_DECISION.md` §5–§6;
`BE_BDF2_QUALIFICATION` em `MUSCL_GAS_POSITIVITY.md` + `CRITICAL_WINDOWS_COMPARISON.csv` (rótulos GFHM/GFH2);
`N401_PERFORMANCE` em `JUNCTION_PROFILING.md` §3.

## Pendências (próxima rodada)

1. Reiniciar o Windows; medir; só então corridas longas.
2. Comutador C⁰ (Reynolds) do fechamento estratificado ao longo da curva acústica do oleoduto → T3C11 em 102,165 s.
3. T4C06/T3C03/T3C12/T4C05/T4C01 desde t = 0; SS2 e SS3 independentes; N101–N401; Δt/4.
4. Jacobiano implícito das faces H4R/H7R; cronômetro por configuração.
5. Limitador MUSCL do gás pela média da célula (mesma forma de `5cd1396`).
6. Teste unitário isolado das configurações 9 e 10 (exige extrair as rotinas contidas).
