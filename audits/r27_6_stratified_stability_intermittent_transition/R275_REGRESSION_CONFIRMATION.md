# R27.6 — Confirmação da regressão R27.5 (gate G0)

Binário: `prims_f_r275_i` (= recompilação limpa de f6309fa, sha256 `b7f3b261c8c2c146…`; ver
`BACKUP_RESTORE_QUALIFICATION.md`). Script: `evidence/r276/tools/qreg276.sh` — arquivos de dados comparados com `cmp`
(monitor, fields, conservation, junction_transmission, boundary_conditions, momentum_ledger, checkpoint,
rejected_proposals, domain_events, front, riser_front, global_balance, restart); `run_status.txt` comparado sem linhas
de tempo e sem diagnósticos acrescentados depois da referência.

| par | referência | resultado | status / tempo final |
|---|---|---|---|
| QR_i_STEP60 | r271 R7q_STEP | **IDÊNTICO** | 0 / 60 s |
| QR_i_R27 | r271 AB_T3C11_R27 | **IDÊNTICO** | 0 / 129,417 s |
| QR_i_C110SL | r272 X_T4C06_C110SL | **IDÊNTICO** | 0 / 115,726 s |
| QR_i_LQ | r272 Y_T4C05_C110S_LQ | **IDÊNTICO** | 6000 / 170,057 s (mesma parada) |
| QR_i_GFR_T4C06 | r273 X_T4C06_GFR | **IDÊNTICO** | 0 / 115,726 s |
| QR_i_GFR_T4C01 | r273 X_T4C01_GFR | **IDÊNTICO** | 0 / 139,537 s |
| QR_i_T3C02_H | r274 Z_T3C02_H | **IDÊNTICO** (900 s completos; na R27.5 só até 638 s) | 0 / 900 s |
| QR_i_GFH_T3C05 | r274 X_T3C05_GFH | difere em `rejected_proposals.csv`, `restart.dat` (5 bytes), contadores | 0 / 64,7012 s |

## Par GFH_T3C05 — causa

* Trajetória **aceita** idêntica (monitor, fields, conservation, … idênticos); difere uma proposta **recusada** em
  t = 41,4543 s (face 3623 avaliada) e os contadores correspondentes (+6/+3/+1).
* A referência `r274/runs/X_T3C05_GFH` foi produzida pelo binário intermediário `prims_f_r274_a` (173e1381), e não pelo
  binário do commit final da R27.4 (1adae47 → `prims_f_r274_d`, 3ae19d43). A diferença de propostas recusadas é,
  portanto, entre binários R27.4, não uma regressão da R27.5.
* Teste decisivo (filas `q8.sh`/`q9.sh`): `prims_f_r274_d` × `prims_f_r275_i` no mesmo par → §3.

## 3. Resultado do teste do binário de referência

`prims_f_r274_d` (recompilação do commit final da R27.4, 1adae47, sha256 `3ae19d43…`) no mesmo par:
**idêntico** a `prims_f_r275_i` e a `prims_f_r276_k` (todos os CSV/DAT, `steps.csv` colunas 1–12, `results` sem
cabeçalho, `run_status` sem tempos e sem diagnósticos novos) e **diferente** da referência `r274/runs/X_T3C05_GFH`
exatamente como eles. Logo a referência foi produzida pelo binário intermediário `prims_f_r274_a` e **não há
regressão** da R27.5 nem da R27.6. PROVEN.

Ação: a referência desse par passa a ser `r276/runs/QR_i_GFH_T3C05` (= 1adae47 = f6309fa = 485ac47); as oito
corridas `QR_i_*` formam o baseline congelado **R275_STRATIFIED_ACOUSTIC_BASELINE** (diretório de resultados
`r276/runs/QR_i_*`, binário `prims_f_r275_i` sha256 `b7f3b261c8c2c146…`; nada foi apagado).

`LEGACY_REGRESSION_GATE = PASS` (8/8).
