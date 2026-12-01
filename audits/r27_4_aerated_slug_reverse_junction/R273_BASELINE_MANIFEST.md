# R27.4 — Baseline congelada `R273_CONSERVATIVE_PHASE_TRANSITION_BASELINE` e ambiente (P0)

## 1. Ambiente medido no início da rodada (01/12/2026 16:20)

| item | valor | leitura |
|---|---|---|
| último boot do Windows | 18/11/2026 06:44 | **não reiniciado** depois da R27.3 |
| C: livre | 6 093 828 096 B = 6,09 GB = 5,68 GiB | piso operacional 5 GiB (5120 MiB): folga ~690 MiB |
| *pagefile* | alocado 29 669 MB (uso 4,9 GB; pico 8,2 GB) | continua expandido (16,5 GB antes da R27.3) |
| memória comprometida | 50 388 / 61 769 MB | o limite cresceu com o *pagefile* |
| RAM física | 32 100 MB (livre 4,97 GB) | — |
| WSL | RAM 13 979 MB, *swap* 32 768 MB livre; boot da VM 27/11 | — |
| ext4 (VHDX) | usado 214 462 MiB; VHDX 230,8 GiB | ~21 GiB de folga interna: gravações no WSL não fazem o VHDX crescer (o VHDX ficou constante durante toda a R27.3) |
| bundles | `r271`, `r272`, `r273_commits.bundle`: `git bundle verify` OK | — |
| HEAD de partida | `8b476c4` em `feature/r27-3-…`, árvore limpa (0 arquivos rastreados modificados) | conforme relatado |

Separação pedida:

| item | estado | motivo |
|---|---|---|
| `SAFE_INTERRUPTION` | PASS | a guarda interrompeu duas vezes na R27.3 sem perda; os lançadores desta rodada verificam C: ≥ 5500 MiB antes de cada corrida |
| `BACKUP_INTEGRITY` | PASS | três bundles verificados |
| `STORAGE_CAPACITY` | **FAIL** | 5,68 GiB livres; a causa (expansão do *pagefile*) só é revertida por reinício do Windows, que é ação do usuário |
| `LONG_CAMPAIGN_READINESS` | BLOCKED | idem |

Escopo adotado: só corridas curtas ou únicas, no máximo 2 simultâneas, sem a guarda de concorrência (a guarda pararia
tudo no piso atual); cada lançador recusa iniciar abaixo de 5500 MiB livres.

## 2. Baseline congelada (sem alterações nesta rodada)

| peça | chave | commit |
|---|---|---|
| forma fatorada do fechamento com limite gasoso | `gas_limit_recovery='FACTORED'` | `e7d7873` |
| limite de célula doadora do líquido com Jacobiano exato (MUSCL pela média) | `liquid_flux_positivity='BOUND'` | `e7d7873`, `5cd1396` |
| Newton restrito a `U₁ ≥ 0` | `newton_liquid_update='ACTIVE_SET'` | `e7d7873` |
| transmissão reversa H4R + face selada por `u_g(U_M) ≥ 0` | `junction_gas_reversal='MIRROR_SLUG'` | `79a4ca6` |
| fechamentos do riser | `SHI_PROFILE`, `SHI2005`, `B1984/VBHERM` | R27.1–R27.2 |
| contornos do topo | `GAS_RESERVOIR` (hipótese física principal), `LIQUID_RESERVOIR` (controle) | R27.2 |
| janelas concluídas | 10/11 (rótulo GFR) | `audits/r27_3_…/CRITICAL_WINDOWS_ABLATION.csv` |
| binário de referência | `prims_f_r273_n` (= `5cd1396`) | — |

Nenhuma variante constitutiva nova do riser é desenvolvida nesta rodada.

## 3. Critérios de não-regressão de T3C02 (congelados antes de qualquer alteração)

Os mesmos seis critérios de `audits/r27_3_…/R272_SS1_GOLDEN_BENCHMARK.md` §4, contra o golden R27.2 (`Z_T3C02_SG`):
SS1 com ≥ 5 ciclos estabelecidos; |T − 79,47 s| ≤ 0,30 s; |ΔP − 0,2083 bar| ≤ 0,002 bar e extremos ±0,001 bar;
12 selos / 11 rupturas em 900 s; 0 kg de líquido pelo topo; balanço |líquido| < 1e-8 kg, |gás| < 1e-11 kg.
Amplitude = excursão total (pico a pico) da pressão na base do riser; semi-excursão = metade.

Critério adicional para as opções novas: onde a configuração nova não é visitada (contadores nulos), a corrida deve ser
idêntica bit a bit à da R27.3.
