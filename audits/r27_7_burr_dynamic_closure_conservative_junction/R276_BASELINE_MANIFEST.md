# R27.7 — P0: integração do PR #8, baseline congelada e recursos

## P0.1 — PR #8 e `main`

| Item | Resultado |
|---|---|
| PR #8 (R27.6) | mergeado pelo dono do repositório após a correção do CI; merge commit `c60ed5d` |
| CI da `main` em `c60ed5d` | run 46935697315 — **success** |
| `git pull` da `main` local | fast-forward para `c60ed5d` (worktree da `main` em WSL; *push*/*fetch* pelo git do Windows, pois o WSL não alcança o GitHub) |
| Branch R27.7 | `feature/r27-7-burr-dynamic-closure-conservative-junction`, criada de `c60ed5d` |
| Tag da baseline | `R276_BURR_STRATIFIED_STABILITY_BASELINE` → `c60ed5dbe48d36f39acecae732856fd1945b1dab` |

## P0.2 — Baseline R27.6 congelada (referência bit a bit da regressão legada)

Binário de referência `prims_f_r276_k` (sha256 `c9ed6ae0…`), execuções em `r276/runs/QR_k_*` (não alteradas nesta rodada):

| Execução | status | t final (s) | sha `monitor.csv` | sha `conservation.csv` |
|---|---:|---:|---|---|
| QR_k_STEP60 | 0 | 60 | d699f176 | c2b0ad32 |
| QR_k_R27 | 0 | 129.417 | 76351173 | 2748e2c6 |
| QR_k_C110SL | 0 | 115.726 | 9c8a37b7 | 01244f40 |
| QR_k_LQ | 6000 | 170.057 | 5f0ed521 | 008b0f06 |
| QR_k_GFR_T4C06 | 0 | 115.726 | c8cc97c6 | de8a9d51 |
| QR_k_GFR_T4C01 | 0 | 139.537 | 24781090 | 625cda76 |
| QR_k_GFH_T3C05 | 0 | 64.701 | 6c7ef181 | 37366ef7 |
| QR_k_T3C02_H | 0 | 900 | 7fdd6e55 | 4d00641e |
| D_T3C11_330 (janela estendida R27.6) | 9621 | 258.570 | 80542418 | — |

T3C02 (benchmark SS1, deck sha `a68a7185`): 11 ciclos SS1, períodos 79,30–79,59 s (média dos 5 últimos 79,48 s pelo
classificador congelado), amplitude 0,208 bar, p_rb máx. 3,057 bar, L_s 28,9 m ≥ s_t.

## P0.3 — Benchmarks dos cinco regimes (adendo)

Os dados experimentais de Baliño, Burr & Nemoto (2010), Tabelas 3–5 (54 casos; P_s = 1, 2 e 3 bar g), foram
transcritos para [`BBN2010_EXPERIMENTAL_CASES.csv`](../../validation/diagnostics/ss1_mesh_20261123/evidence/r277/BBN2010_EXPERIMENTAL_CASES.csv)
(sha256 `e80c221c…`); a ordem das colunas j_g0/j_l0 foi conferida contra os decks R26 (T3C02: j_g 0,11, j_l 0,528).
O PDF de referência não é versionado.

| Regime experimental (5 classes) | Casos | Tipos BBN |
|---|---:|---|
| STABLE | 7 | SF (T3C14, T5C01), PF (T3C16), SLUG (T4C13, T4C14), BF (T4C20, T5C13) |
| OSC | 20 | T3C01, 13, 15, 17–21; T4C15–19; T5C06–12 |
| SS1 | 9 | T3C02–05; T4C08–12 |
| SS2 | 5 | T4C03–07 |
| SS3 | 13 | T3C06–12; T4C01–02; T5C02–05 |

A Tabela 5 (13 casos, 3 bar g) não fazia parte da matriz de 41 casos das rodadas R26/R27. A campanha global
**não** foi iniciada.

Condições de contorno: todas as execuções R27.7 usam as condições dos decks R26 (vazões de entrada de gás e líquido da
tabela, separador à pressão P_s) e, no conjunto qualificado R27.4, `outlet_backflow='GAS_RESERVOIR'` (o topo não
alimenta líquido externo; R27.1 mostrou que a alimentação de líquido pelo topo mascarava falhas). Nenhum parâmetro
é ajustado por caso.

## P0.4 — Recursos

- Disco C: 46 GB livres no início da P2 (meta 20 GiB, alerta 10 GiB, piso 5 GiB): **PASS**. Nenhuma limpeza
  foi necessária nesta rodada; pagefile e VHDX não foram tocados.
- Uma execução pesada por vez (fila sequencial `q1`→`q4`, guarda `guard276.sh` com orçamento de lançamento).
