# R27.5 — Regressões

## 1. Critério (congelado antes das corridas)

Com as opções novas desligadas (`junction_t1_acoustic_curve` ≠ `INTEGRAL`, `junction_h7r_scale = 'GAS'`), todos os
arquivos de dados de uma corrida devem ser **bit a bit idênticos** aos da referência; em `run_status.txt` só podem diferir
as linhas de diagnóstico novas (`reverse_face_jacobian_onesided_columns`, `junction_g0_decisions_after_unsolvable_zc`,
`junction_face_solves_refused_…`, `junction_face_cpu_s_…`, `acoustic_integral_curves_and_located_switches`) e os tempos de
CPU/parede. Ferramenta: `qchk.sh` (comparação por `cmp` de todos os arquivos de dados; filtro das linhas novas).

## 2. Resultado com o binário `h` (antes da correção do §3)

| corrida | referência | dados | `run_status` além do novo | veredito |
|---|---|---|---|---|
| `QR_h_STEP60` (T3C02, 60 s) | `r271/runs/R7q_STEP` | idênticos | 0 linhas | PASS |
| `QR_h_R27` (T3C11, R27) | `r271/runs/AB_T3C11_R27` | idênticos | 0 | PASS |
| `QR_h_C110SL` (T4C06) | `r272/runs/X_T4C06_C110SL` | idênticos | 0 | PASS |
| `QR_h_LQ` (T4C05) | `r272/runs/Y_T4C05_C110S_LQ` | idênticos | 0 | PASS |
| `QR_h_GFR_T4C06` | `r273/runs/X_T4C06_GFR` | idênticos | 0 | PASS |
| `QR_h_GFR_T4C01` | `r273/runs/X_T4C01_GFR` | idênticos | 0 | PASS |
| `QR_h_GFH_T3C05` (R27.4 H7R) | `r274/runs/X_T3C05_GFH` | **`rejected_proposals.csv` difere em 1 linha** | 11 | **FAIL** |
| `QR_h_T3C02_H` (T3C02, 900 s) | `r274/runs/Z_T3C02_H` | prefixo idêntico até t = 638,2 s em 10 arquivos; `steps.csv` difere só nas colunas de CPU/parede (12–14) | — | PASS no prefixo (interrompida pela parada de emergência) |

### Diagnóstico da falha

`rejected_proposals.csv`, t = 41,454 s: na R27.4 a proposta foi recusada pela face (status 3623, código 53, `FACE`,
pressão `NaN`); com `h` a face resolve e a proposta é recusada por outro critério. A trajetória aceita (todos os outros
arquivos de dados) é idêntica. Causa: `face_fd_col` (Jacobiano por diferenças das faces H4R/H7R) aplicava o recurso
unilateral também sem as opções novas e avaliava a amostra `U − h` mesmo quando `U + h` já falhava; isso muda
contadores (`junction_seal_map_evaluations_total` +6, `liquid_flux_limited_face_evaluations` +3,
`outlet_kinematic_changed_mixture_pure` +1) e o resultado de uma face numa proposta recusada.

A linha `junction_h4_illinois_retries_and_full_solves` também aparece só na corrida nova; o código que a escreve é da
R27.4 e já existia quando a referência `X_T3C05_GFH` foi gerada por um binário intermediário da R27.4 — não é efeito da
R27.5.

## 3. Correção

`face_fd_fallback = curve_int_on .or. h7r_mix_scale`: sem as opções da R27.5, `face_fd_col` executa as mesmas
chamadas da R27.4, na mesma ordem (`U + h`; falha → coluna falha; depois `U + 2h` com `fwd`, senão `U − h`), e a mesma
fórmula. Compilado (`build_i`, `-O2`, sem erros). A igualdade do caminho padrão é **por construção** (mesmas chamadas e
mesma aritmética).

A corrida de confirmação `QR_i_GFH_T3C05` (~7 min de CPU) **não foi executada**: C: está em 4,71 GiB, abaixo do piso
de 5 GiB, desde a parada de emergência. Primeiro item da próxima sessão, após o reinício do Windows. As corridas `IM`,
`H2M`, `GFI` e `HP` foram feitas com `h`: com `INTEGRAL` ou `MIXTURE` o recurso continua ligado (resultados válidos);
`HP` (configuração R27.4) reproduziu a janela T3C05 com 283/289 H7R e conclusão, como a R27.4 — o contador de propostas
recusadas é o único efeito.

## 4. Testes

| conjunto | resultado |
|---|---|
| unitários oficiais (`scripts/run_unit_tests.py`, -O0 `-fcheck=all`, FPE *traps*) com o código final | 47/47 (§5) |
| `pytest` (reconciliação P0.4) | 150/150 + 22/22 (`PYTHON_COLLECTION_RECONCILIATION.md`) |

## 5. Unitários com o código final

`scripts/run_unit_tests.py --timeout 600` no código final (com `face_fd_fallback`): **47/47 PASS**. Uma primeira
execução com o *timeout* padrão (180 s) deu 46/47 por `TIMEOUT` de `test_kinematic_reservoir`, que leva ~272 s em
`-O0 -fcheck=all` (já era assim na execução oficial anterior da rodada); não é falha de asserção.

## 6. Veredito

`LEGACY_REGRESSION_GATE`: os dados das trajetórias aceitas são idênticos em 8/8 comparações; a diferença de uma
proposta recusada foi corrigida no código, mas a confirmação por corrida está pendente → **FAIL até a confirmação**
(não se classifica como PASS sem a corrida). `SS1_T3C02_BENCHMARK = PRESERVED` (prefixo de 638 s bit a bit idêntico; o
na referência R27.4 de 900 s o T3C02 tem 0 soluções de face reversa e 0 tentativas H7R, logo praticamente não visita
o caminho corrigido).
