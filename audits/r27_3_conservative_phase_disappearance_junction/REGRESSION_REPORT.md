# R27.3 — Regressão

Dois portões separados: **LEGACY_REGRESSION_GATE** (padrões e variantes anteriores inalterados bit a bit) e
**NEW_VARIANT_QUALIFICATION_GATE** (qualificação das opções novas).

## 1. Portão legado

| verificação | binário | resultado |
|---|---|---|
| testes unitários oficiais (`scripts/run_unit_tests.py`: `-O0 -fcheck=all -finit-real=snan -ffpe-trap=invalid,zero,overflow`) | árvore em `5cd1396` | **47/47 PASS** (46 herdados + `test_factored_gas_limit`; `evidence/regression/unit_tests_official.log`). Uma execução anterior deu 46/47 por *timeout* de `test_kinematic_reservoir` com 4 corridas concorrentes e a árvore mudando; refeita isolada: PASS |
| referência SS1 padrão, 60 s (`r271/runs/R7q_STEP`) | `c` (79a4ca6), `m`, `n` (5cd1396) | IDÊNTICO bit a bit (todos os CSV e `run_status` sem tempos) |
| fixture de variante R27.1 (`r271/runs/AB_T3C11_R27`) | `c`, `n` | IDÊNTICO |
| janela R27.2 reservatório líquido (`r272/runs/X_T4C06_C110SL`) | `c`, `n` | IDÊNTICO |
| janela R27.2 opções LQ (`r272/runs/Y_T4C05_C110S_LQ`) | `n` | IDÊNTICO (mesma parada 6000 em 170,057 s) |
| janela R27.2 reservatório gasoso (`r272/runs/X_T4C06_C110S`) | `b`, `n` | **DIFERE**: mesma parada no mesmo instante (96,314 s), código 6000 × 3090 da referência. Explicado: a referência foi gerada antes do commit `3b9d23d` (peças sem chave do líquido evanescente da R27.2); a ablação G3 (as duas peças desligadas) reproduz 3090 no mesmo instante. Não é regressão desta rodada |
| release `n` × release `c` na janela T4C06 com a configuração completa | `n` | IDÊNTICO (as correções de `5cd1396` só atuam com MUSCL ou com quociente em *overflow*) |
| golden T3C02 desde t = 0 (`R272_SS1_GOLDEN_BENCHMARK.md` §4) | `c` | PASS nos 6 critérios |

`LEGACY_REGRESSION_GATE = PASS`.

## 2. Portão das variantes novas

| item | resultado |
|---|---|
| janelas críticas com topo gasoso (GFR) | 9/10 (+ T3C06: 10/11); T3C05 = 9621 |
| MUSCL, BDF2 (4 janelas cada) | 4/4, 4/4 |
| corridas próprias desde t = 0 | T3C02 SS1 (preservado), T3C03 e T4C06 INDETERMINATE, T3C11 parada 9621 em 102 s, T3C12/T4C05/T4C01/SS2/SS3 independentes NOT_RUN |
| depuração (check_all) | defeito de *overflow* encontrado e corrigido; janela T4C06 concluída |
| convergência | temporal 2 níveis; espacial NOT_RUN |

`NEW_VARIANT_QUALIFICATION_GATE = INCOMPLETE`.

## 3. Balanços e positividade (todas as corridas concluídas)

* massa: líquido ≤ 4,0e-10 kg, gás ≤ 4,5e-13 kg (máximos absolutos por passo); `top_liquid_inflow_kg = 0`;
* quantidade de movimento: resíduo convergido ≤ 1e-10 (tolerância inalterada), *ledger* `momentum_ledger.csv` em todas;
* positividade: `U₁ ≥ 0` com zeros exatos, sem piso; `U₂` mínimo 1e-145 … 1e-19 (gás evanescente da R18, positivo).

## 4. Incidentes operacionais (sem perda de dados)

| hora | evento | ação |
|---|---|---|
| 08:14–09:00 | memória comprometida do Windows a < 6 GB do limite (processos do Windows; WSL ~5 GB) → guarda em `COMMIT_PAUSE` | margem reduzida a 2–3 GB; despejo da *page cache* dos resultados (`posix_fadvise`, sem privilégio) |
| 09:01 | **parada PREVENTIVA**: C: caiu de 20 GB para 10,8 GB — o Windows expandiu o *pagefile* (16,5 → 22,7 GB) | guarda matou 3 corridas (janelas de ablação, refeitas depois); fila reorganizada com no máximo 2 corridas |
| 13:45 | **segunda parada PREVENTIVA**: C: 5,7 GB (piso 5 GiB); *pagefile* chegou a 30,3 GB | nenhuma corrida ativa; todos os lançadores interrompidos; corridas pendentes marcadas `NOT_RUN` |

Causa comum: expansão automática do *pagefile* do Windows sob pressão de memória comprometida. O *pagefile* só encolhe
num reinício do Windows. Nenhuma ação administrativa foi tomada (proibido). Arquivos preservados:
`r273/guard/STOP_PREVENTIVE.20261201T0901`, `r273/guard/STOP_PREVENTIVE` (13:45).

`OPERATIONAL_SAFETY = PASS` (piso respeitado; nenhuma perda; nenhuma ação administrativa).
