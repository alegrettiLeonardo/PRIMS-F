# R27.4 — Regressão

## 1. LEGACY_REGRESSION_GATE (binário final `prims_f_r274_d` = `a79869d`)

| verificação | resultado |
|---|---|
| testes Fortran oficiais (`run_unit_tests.py`, `-O0 -fcheck=all -finit-real=snan -ffpe-trap=invalid,zero,overflow`) | **47/47 PASS** (`evidence/regression/unit_tests_official.log`) |
| pytest | **134 passed**; 3 módulos de teste não coletáveis (`test_apparent_order`, `test_boundary_series_audit`, `test_burr15_campaign_analysis`): os módulos que importam não existem nesta árvore (falha pré-existente, nenhum arquivo foi removido nesta rodada; a R27.2 registrava 150 + 22) — `evidence/regression/pytest.log` |
| SS1 padrão 60 s (`r271/R7q_STEP`) | IDÊNTICO bit a bit (`c`, `d`) |
| fixture de variante R27.1 (`r271/AB_T3C11_R27`) | IDÊNTICO (`c`, `d`) |
| janela R27.2 reservatório líquido (`r272/X_T4C06_C110SL`) | IDÊNTICO (`c`, `d`) |
| janela R27.2 opções LQ (`r272/Y_T4C05_C110S_LQ`) | IDÊNTICO (`c`, `d`; mesma parada 6000) |
| R27.3 `MIRROR_SLUG` janela T4C06 (`r273/X_T4C06_GFR`) | IDÊNTICO (`c`, `d`) |
| R27.3 `MIRROR_SLUG` janela T4C01 com 70 soluções H4R (`r273/X_T4C01_GFR`) | IDÊNTICO (`c`; `d` em `logs/qreg_d.log`) |
| T3C02 desde t = 0 (900 s), configuração final `MIRROR_H7R` | **IDÊNTICO bit a bit** à R27.3 (`Z_T3C02_GFR`): H7R nunca visitada; SS1, T 79,48 s, ΔP 0,208 bar, 12/11 selos, 0 kg pelo topo — os seis critérios congelados passam |

`LEGACY_REGRESSION_GATE = PASS`.

## 2. Causalidade de H7R (ablação integrada)

| janela | GFR (R27.3) × GFH (R27.4) | leitura |
|---|---|---|
| T4C06, T4C05, T3C04, T4C09, T3C03, T3C11, T3C12 | todos os CSV idênticos; H7R 0 | H7R não visitada |
| T4C01, T3C08, T3C06 | trajetória aceita idêntica; só `rejected_proposals.csv` difere; H7R 3, 1, 4 | H7R visitada só em propostas rejeitadas do Newton |
| **T3C05** | GFR: parada 9621 em +6,05 s; GFH: **concluída** | a única mudança de trajetória é a de T3C05, causada por H7R (283 soluções) |

Otimizações: nenhuma implementada (não há ablação on/off).

## 3. NEW_VARIANT_QUALIFICATION_GATE

| item | resultado |
|---|---|
| janelas críticas com topo gasoso (GFH) | **10/10** (11/11) |
| MUSCL + H7R (GFHM) | **4/4** (T3C05, T4C01, T4C06, T3C12); T3C05: 15 soluções H7R, 977 H4R, 9 *gap seals*; T4C06: 24 *gap seals*; gás mínimo > 0 em todas (1e-89 … 1e-15 kg/m³) |
| BDF2 + H7R (GFH2) | **3/4**: T4C01, T4C06, T3C12 concluídas; **T3C05 para em 9621 a +9,9 s**: 320 tentativas H7R, 153 soluções, **167 falhas do Newton de seis incógnitas** |
| T3C11 desde t = 0 | para em 102,165 s (H4, comutador C⁰ do fechamento estratificado) |
| SS2/SS3 desde t = 0 | não demonstrados |
| convergência, N401 | NOT_RUN |
| depuração (`check_all` de `a79869d`) | janela T3C05 com H7R **concluída** no build de depuração, sem exceção de ponto flutuante nem erro de verificação |
| binário final × binário das janelas (`d` × `a`), T3C05 | trajetória aceita idêntica; só `rejected_proposals.csv` difere (retentativas de H4 em propostas rejeitadas) |

`NEW_VARIANT_QUALIFICATION = INCOMPLETE`.

## 4. Conservação

Todas as corridas concluídas: |balanço de líquido| ≤ 4,0e-10 kg (T3C02, 900 s), ≤ 4,6e-12 kg (T3C05 com H7R);
|gás| ≤ 1,8e-13 kg; 0 kg de líquido pelo topo; massas não negativas (`U₁ ≥ 0` com zeros exatos; gás mínimo > 0).
Fluxo único por face em todas as configurações (H4R e H7R incluídas) → identidade discreta de conservação do
integrador preservada; não há remapeamento novo nesta rodada.
