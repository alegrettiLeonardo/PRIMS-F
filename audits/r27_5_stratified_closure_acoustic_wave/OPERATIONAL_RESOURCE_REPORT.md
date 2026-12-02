# R27.5 — Recursos operacionais e baseline R27.4 (P0.1–P0.3)

Este documento consolida `R274_BASELINE_MANIFEST` e o relatório de recursos.

## 1. Ambiente medido (02/12/2026)

| item | valor |
|---|---|
| último boot do Windows | 18/11/2026 06:44 — **não reiniciado** |
| C: livre | 7 066 095 616 B = 7,07 GB = 6,58 GiB (piso operacional 5 GiB → folga 1,58 GiB) |
| *pagefile* | alocado 28 763 MB (uso 4,4 GB; pico 8,2 GB) |
| memória comprometida | 49 111 / 60 863 MB |
| RAM | 32 100 MB (livre 3,7 GB); WSL 13 979 MB, *swap* 32 GB livre |
| VHDX do WSL | 230,8 GiB alocados; ext4 usado 215 105 MiB = 210 GiB → ~20 GiB de folga interna (gravações no WSL não crescem o VHDX) |
| outros volumes | `Q:` 6,0 GB livres; `X:` 8,8 TB livres (não autorizado como destino; não usado) |
| bundles | `r271`, `r272`, `r273`, `r274_commits.bundle`: `git bundle verify` OK |
| HEAD de partida | `1adae47` (`feature/r27-4-…`), árvore limpa |

`BACKUP_INTEGRITY = PASS`; `SAFE_INTERRUPTION = PASS` (lançadores recusam iniciar com C: < 5500 MiB; guarda da R27
disponível); `STORAGE_CAPACITY = FAIL` (pagefile expandido; sem reinício); `LONG_CAMPAIGN_READINESS = BLOCKED`.

Escopo: corridas curtas ou de replay, ≤ 2 simultâneas; nenhuma campanha.

## 1a. Parada de emergência (02/12/2026, fim da rodada)

Durante as janelas `IM` e a regressão `QR_h_T3C02_H` (≤ 4 processos), o *pagefile* cresceu de 28,7 GB para 32,8 GB
(memória comprometida 52,3 / 64,9 GB; o cache de páginas do WSL conta como comprometido) e o C: caiu para **2,37 → 2,31
GB livres**, abaixo do piso de 5 GiB. Ações (dentro do autorizado, sem mudanças administrativas): todas as corridas e
lançadores da R27.5 parados por PID; nenhum processo remanescente; cache de páginas do WSL liberado por
`posix_fadvise(DONTNEED)` nos diretórios de resultados (30,6 GB indicados). O *pagefile* não encolhe sem reinício.
Medida posterior: C: = **4,71 GiB** livres (ainda abaixo do piso). Efeito colateral: a limpeza automática do Windows
apagou o *scratchpad* da sessão (scripts de lançamento auxiliares); os dados, logs e decks no WSL estão íntegros e os
scripts relevantes estão descritos nos documentos. Corridas interrompidas: `QR_h_T3C02_H` (630 s de 900 s), janelas
`IM` restantes (T4C01 em andamento; T4C05…T3C06 não iniciadas), `I2M`/`IMM` não iniciadas.

Depois da parada só foram executados: compilação (alteração de regressão abaixo) e os testes unitários curtos.

`SAFE_INTERRUPTION = PASS` (a parada funcionou, sem perda de dados), mas isso **não** qualifica a capacidade:
`STORAGE_CAPACITY = FAIL`. **Reiniciar o Windows é pré-requisito para qualquer nova corrida.**

## 2. Baseline congelada `R274_REVERSE_JUNCTION_BASELINE`

Commits `a79869d` (H7R, robustez H4, critério selado, guarda de *overflow*), `95cef32`, `1adae47`; binário
`prims_f_r274_d`; janelas GFH 10/10 (+T3C06); MUSCL 4/4, BDF2 3/4; T3C02 bit a bit igual à R27.3; FACTORED real128.
Nenhuma alteração desses caminhos nesta rodada (as opções novas são *opt-in*).

## 3. Critérios de não-regressão do T3C02 (congelados antes das alterações)

Os seis critérios da R27.3 (`audits/r27_3_…/R272_SS1_GOLDEN_BENCHMARK.md` §4) contra o golden R27.2. Para uma variante
que altere o fechamento ou a curva acústica (fisicamente distinta): SS1; |ΔT| ≤ 1 % do golden; |ΔΔP| ≤ 2 %; mesmo
número de selos ± 1 em 900 s; 0 kg de líquido pelo topo; balanços como antes — e a diferença deve ser explicada.
