# R27.6 — Relatório de regressão

## 1. Binário final com opções padrão (`prims_f_r276_k`, commit 485ac47, sha256 `c9ed6ae0aefb2654…`)

Recompilação limpa de `git archive 485ac47` reproduz o mesmo sha256 (identidade binária PROVEN). Script
`qreg276.sh` (mesmas regras do gate G0, `R275_REGRESSION_CONFIRMATION.md`):

| par | referência | resultado |
|---|---|---|
| QR_k_STEP60 | r271 R7q_STEP | **IDÊNTICO** |
| QR_k_R27 | r271 AB_T3C11_R27 | **IDÊNTICO** |
| QR_k_C110SL | r272 X_T4C06_C110SL | **IDÊNTICO** |
| QR_k_LQ | r272 Y_T4C05_C110S_LQ | **IDÊNTICO** (status 6000 em 170,057 s, como a referência) |
| QR_k_GFR_T4C06 | r273 X_T4C06_GFR | **IDÊNTICO** |
| QR_k_GFR_T4C01 | r273 X_T4C01_GFR | **IDÊNTICO** |
| QR_k_GFH_T3C05 | r274 X_T3C05_GFH | difere da referência como `prims_f_r275_i` (proposta recusada em 41,4543 s); **idêntico a QR_i_GFH_T3C05** (todos os CSV/DAT; `steps.csv` colunas 1–12; `run_status` sem tempos) |
| QR_k_T3C02_H | r274 Z_T3C02_H | **IDÊNTICO** (900 s completos) |

Conclusão: as opções `stratified_stability` e `interfacial_velocity_transition` são **inertes com os valores padrão**
(`LEGACY_REGRESSION_GATE` = ver §3).

## 2. Testes

| conjunto | resultado |
|---|---|
| unitários Fortran (`scripts/run_unit_tests.py --timeout 600`) | **49/49 PASS** (47 anteriores + `test_stratified_kh` 56 verificações + `test_interfacial_transition` 406 verificações) |
| `PYTHONPATH=scripts python3 -m pytest -q tests` | **150/150 PASS** |
| `validation/diagnostics/ss1_mesh_20261123` (`PRIMS_BIN` = binário final, `PRIMS_BASE` = deck X_T3C05_IM) | **22/22 PASS** (22 coletados) |
| `git diff --check` | limpo |
| CI GitHub (`make test`, compilação com verificações de execução) | 756d259: 48/49 — `test_kinematic_reservoir` TIMEOUT no orçamento padrão de 180 s (teste de ≈ 270 s, 870 339 verificações, existente desde a R27.2; primeira publicação destas rodadas no CI). 7366ee8 (`--timeout 600` no alvo `test`, o mesmo das qualificações locais; nenhuma tolerância numérica muda): **49/49 PASS**, 123 testes de salvaguardas OK |

## 3. Par GFH_T3C05 e binário de referência

`prims_f_r274_d` (recompilação do commit final da R27.4, 1adae47, sha256 `3ae19d43…`) no mesmo par:
**idêntico** a `prims_f_r275_i` e a `prims_f_r276_k` (todos os CSV/DAT, `steps.csv` colunas 1–12, `results` sem
cabeçalho, `run_status` sem tempos e sem diagnósticos novos) e **diferente** da referência `r274/runs/X_T3C05_GFH`
exatamente como eles. Logo a referência foi produzida pelo binário intermediário `prims_f_r274_a` e **não há
regressão** da R27.5 nem da R27.6. PROVEN.

Ação: a referência desse par passa a ser `r276/runs/QR_i_GFH_T3C05` (= 1adae47 = f6309fa = 485ac47); as oito
corridas `QR_i_*` formam o baseline congelado **R275_STRATIFIED_ACOUSTIC_BASELINE** (diretório de resultados
`r276/runs/QR_i_*`, binário `prims_f_r275_i` sha256 `b7f3b261c8c2c146…`; nada foi apagado).

`LEGACY_REGRESSION_GATE = PASS` (8/8).
