# R27.7 — P5: regressões

Binário final `prims_f_r277_c` (sha256 `1b2d23d87931a45a…`), fontes do commit `6b17a6c`, gfortran com as flags do
`Makefile` (sem fast-math).

## LEGACY_REGRESSION_GATE (opções padrão; bit a bit contra a baseline R27.6 congelada)

Script `evidence/r276/tools/qreg276.sh` (compara `monitor.csv`, `conservation.csv` e `run_status.txt`, exceto
tempos de parede) contra `r276/runs/QR_k_*` (binário `prims_f_r276_k`):

| Execução | Resultado | status | t final (s) |
|---|---|---:|---:|
| QR_c_STEP60 | **IDENTICAL** | 0 | 60 |
| QR_c_R27 | **IDENTICAL** | 0 | 129.417 |
| QR_c_C110SL | **IDENTICAL** | 0 | 115.726 |
| QR_c_LQ | **IDENTICAL** | 6000 | 170.057 |
| QR_c_GFR_T4C06 | **IDENTICAL** | 0 | 115.726 |
| QR_c_GFR_T4C01 | **IDENTICAL** | 0 | 139.537 |
| QR_c_GFH_T3C05 | **IDENTICAL** | 0 | 64.701 |
| QR_c_T3C02_H (SS1, 900 s) | **IDENTICAL** | 0 | 900 |

**LEGACY_REGRESSION_GATE = PASS (8/8 bit a bit).** T3C02 preservado: período de 79,48 s, amplitude de
0,208 bar, SS1, exatamente os da referência.

O status 6000 de LQ é o da referência: um caso de limite conhecido, reproduzido sem alteração.

## Testes

| Suíte | Resultado |
|---|---|
| `git diff --check` | limpo |
| `make test` (Fortran) | **49/49** |
| `pytest tests` (Python, `PYTHONPATH=scripts`) | **150/150** |
| `pytest validation/diagnostics/ss1_mesh_20261123` com `PRIMS_BIN` = binário final e `PRIMS_BASE` = deck M26_T3C02 (solver real em modo *parse-only*) | **22/22** (sem `PRIMS_BASE`: 21 + 1 ignorado) |

## NEW_VARIANT_QUALIFICATION_GATE (separado do legado)

Variante `DYNAMIC_BURR` + `SUBCELL` + `BURR_TD`, opt-in: janelas críticas em
[CRITICAL_FAILURES](CRITICAL_FAILURES_9623_9624_9621_T3C11.md) e cinco regimes em
[FIVE_REGIME_QUALIFICATION](FIVE_REGIME_QUALIFICATION.md). Não há referência bit a bit para a variante: o critério
de aprovação é físico (conservação, admissibilidade, consistência de regime, classificação congelada).

## Não executado

- Campanha de 41 (ou 54) casos: proibida nesta rodada.
- Convergência espacial e temporal da variante, perfil N401 e otimização H4: **NOT_RUN** (orçamento consumido
  pelas janelas críticas e pelos cinco regimes).
