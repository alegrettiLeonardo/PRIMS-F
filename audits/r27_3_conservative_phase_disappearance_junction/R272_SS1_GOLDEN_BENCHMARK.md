# R27.3 — Benchmark congelado `R272_SS1_T3C02_GOLDEN`

Caso 2 da Tabela 3 de Balino, Burr & Nemoto (2010): `Ps` = 2,08 ± 0,03 bar a, `j_g0` = 0,11 m/s, `j_l0` = 0,528 m/s,
regime experimental SS1.

## 1. Identificação

| item | valor |
|---|---|
| corrida | `…/PRIMS-F-ss1-mesh-results-20261123/r272/runs/Z_T3C02_SG` (900 s desde t = 0, estado estacionário próprio) |
| código | commit `3b9d23d` (R27.2), árvore limpa (`source_diff_sha256 = null`) |
| binário | SHA-256 `47c2372baaacfc801a325c9a17ea76192254e635a0e6e522e0f86dde8f7384da` |
| deck efetivo | `r272/decks/Z_T3C02_SG.nml`, SHA-256 `e7e492e7…0eff3` (base `ce05a092…f01c784`), manifesto em `MANIFEST.json` |
| fechamento | `bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE'` (`closure_contract.txt`) |
| contorno do topo | `outlet_backflow='GAS_RESERVOIR'` (conexão exposta ao gás) |
| numérico | `recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'`, BE, Roe 1ª ordem, N = 51 + 51 |
| arquivos congelados | todos os arquivos do diretório da corrida (séries, campos, frentes, selos, balanços, `checkpoint.dat`, `restart.dat`); SHA-256 de cada um em `evidence/golden/cycles_T3C02.json` |

Nada foi copiado para o repositório além dos resumos em `evidence/golden/` (os dados brutos ficam fora do git, como
nas rodadas anteriores).

## 2. Verificação nos dados brutos (não nos relatórios)

`evidence/golden/classify_T3C02.json` (classificador congelado da R26) e `cycles_T3C02.json` (`monitor.csv`,
SELO = vazão mássica de gás na base passa a ≤ 0):

| grandeza | relatório R27.2 | dados brutos (esta rodada) |
|---|---|---|
| classe | SS1 | SS1 (bloqueio em todos os ciclos; `L_s` = 28,86 m > `s_t` = 12,5463 m) |
| período médio (7 ciclos estabelecidos) | 79,5 s | 79,47 s (ciclos 2–11: 79,34 … 79,55 s) |
| amplitude | 0,208 bar | 0,2083 bar — **excursão total (pico a pico)** da pressão na base do riser; semi-excursão 0,104 bar |
| `p_min` / `p_max` na base | 2,8487 / 3,0571 bar | 2,8487–2,8491 / 3,0568–3,0571 bar |
| tempo bloqueado por ciclo | 59,1 s | 58,96 … 59,18 s |
| ciclos estabelecidos | 7 | 7 |
| selos / rupturas | 12 / 11 | 12 / 11 (`run_status.txt`; 12 eventos também em `monitor.csv`) |
| líquido entrando pelo topo | zero | `min(ṁ_l,saída)` = +0,467 kg/s (nunca negativo); integral da parte negativa = 0 kg exato |
| balanço de massa | — | líquido 4,0e-10 kg, gás 1,7e-13 kg (máximo absoluto) |

## 3. Comparação com BBN e com o experimento

| | período | Δ período | ΔP pico a pico na base | Δ ΔP |
|---|---|---|---|---|
| experimento (BBN Tab. 3, caso 2) | 85,6 s | — | 0,51 bar | — |
| modelo BBN (2010) | 80,4 s | −6,1 % vs. exp. | 0,22 bar | −57 % vs. exp. |
| golden R27.2 | 79,47 s | −1,2 % vs. BBN; −7,2 % vs. exp. | 0,208 bar | −5,3 % vs. BBN; −59 % vs. exp. |

A amplitude do PRIMS-F e a do modelo BBN usam a mesma definição (excursão total na base do riser). A diferença de
amplitude em relação ao experimento é comum aos dois modelos e não foi ajustada.

## 4. Critérios quantitativos de não-regressão (definidos antes da comparação da R27.3)

Uma configuração candidata **não regride** o benchmark se, desde t = 0 e em 900 s:

1. classe SS1 pelo classificador congelado, ≥ 5 ciclos estabelecidos;
2. |T − 79,47 s| ≤ 0,30 s (3× a dispersão ciclo a ciclo do golden, ±0,10 s);
3. |ΔP − 0,2083 bar| ≤ 0,002 bar; `p_min`, `p_max` dentro de ±0,001 bar;
4. 12 selos e 11 rupturas;
5. líquido entrando pelo topo = 0 kg exato;
6. balanço de massa: |líquido| < 1e-8 kg, |gás| < 1e-11 kg.

## 5. Resultado da configuração completa da R27.3

`r273/runs/Z_T3C02_GFR` (binário do commit `79a4ca6`; golden + `gas_limit_recovery='FACTORED'
newton_liquid_update='ACTIVE_SET' liquid_flux_positivity='BOUND' junction_gas_reversal='MIRROR_SLUG'`):

| critério | valor | resultado |
|---|---|---|
| 1 | SS1, 7 estabelecidos, `L_s` = 28,88 m | PASS |
| 2 | T = 79,48 s (Δ = +0,01 s) | PASS |
| 3 | ΔP = 0,2083 bar; `p_min` 2,8486–2,8492; `p_max` 3,0568–3,0571 | PASS |
| 4 | 12 / 11 | PASS |
| 5 | 0 kg (`min ṁ_l` = +0,4665 kg/s) | PASS |
| 6 | ver `REGRESSION_REPORT.md` | PASS |

Nenhuma solução de transmissão reversa foi usada no T3C02 (contador 0): o ciclo SS1 de referência não visita a
configuração nova. 80 passos rejeitados em 14 524 aceitos.

`R272_SS1_BENCHMARK = PASS` (congelado e reproduzido pela configuração da R27.3).
