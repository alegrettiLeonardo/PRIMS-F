**Binário final da rodada: `prims_f_r278_k`**, sha256 `e9a54648…`, configuração K_R (§8). As §1–§4 valem para
`r278_e`, a §6 para `r278_g`, a §7 para `r278_i`/`r278_j` e a §8 para `r278_k`. O opt-in CONTRACT (`r278_l`,
configuração separada K_S, não final) está na §9.

Binário anterior: `prims_f_r278_e`, sha256 `364ee6b27d043b0d…`, fontes `scr/` do commit `9437da1`. Resultados brutos:
`~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r278/logs/`.

## 1. Regressão bit a bit dos padrões (LEGACY) — `qreg276.sh`, 8 pares R27.5/R27.7

Critério: todos os arquivos de dados idênticos (`cmp`); `steps.csv` idêntico exceto CPU/parede; `run_status.txt`
idêntico exceto linhas de tempo e diagnósticos acrescentados depois da referência (`NEWDIAG`).

| par | referência | resultado | estado final |
|---|---|---|---|
| QR_r278e_STEP60 | r277/runs/QR_c_STEP60 | **IDENTICAL** | 0, 60 s |
| QR_r278e_R27 | r277/runs/QR_c_R27 | **IDENTICAL** | 0, 129,417 s |
| QR_r278e_C110SL | r277/runs/QR_c_C110SL | **IDENTICAL** | 0, 115,726 s |
| QR_r278e_LQ | r277/runs/QR_c_LQ | **IDENTICAL** | 6000, 170,057 s (mesmo estado da referência) |
| QR_r278e_GFR_T4C06 | r277/runs/QR_c_GFR_T4C06 | **IDENTICAL** | 0, 115,726 s |
| QR_r278e_GFR_T4C01 | r277/runs/QR_c_GFR_T4C01 | **IDENTICAL** | 0, 139,537 s |
| QR_r278e_GFH_T3C05 | r277/runs/QR_c_GFH_T3C05 | **IDENTICAL** | 0, 64,701 s |
| QR_r278e_T3C02_H | r277/runs/QR_c_T3C02_H | **IDENTICAL** | 0, 900 s |

**8/8 IDENTICAL** (q17, 2026-12-03 19:31–20:18, `logs/qreg_r278e.log`). Todas as opções novas da R27.8
(`junction_trace_regime`, `burr_probe_basis`, `junction_t1_acoustic_substeps`, `junction_t1_curve_events`) são
opt-in com padrão bit a bit idêntico. **LEGACY_REGRESSION_GATE = PASS.**

O binário intermediário `prims_f_r278_c` (FROZEN sem teste de direção) teve a regressão interrompida por estar
superado (`r276/logs/qreg_r278c.log`). A regressão do binário K `prims_f_r278_a` estava na q13, cancelada antes de
iniciar. Seu código está contido no de `r278_e`, e a regressão acima cobre os dois.

## 2. Testes unitários Fortran (`make test`)

`prims_f_r278_e`: **49/49 PASS** (`logs/maketest_r278e.log`; `tmp/unit_tests/summary.json`).

## 3. Builds

| build | flags | resultado |
|---|---|---|
| release (`make`) | `-std=f2018 -O2 -Wall -Wextra -fimplicit-none` | rc = 0, 0 erros (`logs/build_e.log`). Avisos: 302, sendo 6 no código novo, todos `-Wcompare-reals` em guardas de igualdade exata intencionais (`p1==p0`, `dp==0`, `e0(k)==0`) |
| check_all (`make check_all`) | `-O0 -g3 -fcheck=all -ffpe-trap=invalid,zero,overflow -finit-real=snan` | §4 |

## 4. Verificação em tempo de execução do código novo (check_all)

Reprodutor RP_K8_T3C11_FE2: restart de K8_T3C11 em 572,15 s, K_E (FROZEN, M = 2), até 600 s. É a janela com 59 226
eventos localizados. Binário `prims_f_r278_e_chk` (sha256 `856081604e2e9517…`, `make check_all` das mesmas
fontes, rc = 0).

| métrica | -O2 (`prims_f_r278_e`) | check_all (-O0, -fcheck=all, FPE traps, snan) |
|---|---|---|
| término | COMPLETED 600 s | **COMPLETED 600 s**, nenhuma violação de limites, nenhuma armadilha de FPE |
| curvas INTEGRAL / eventos localizados | 96 113 / 59 226 | 95 061 / 58 904 |
| transversais / tangências / deslizamentos | 59 226 / 0 / 0 | 58 904 / 0 / 0 |

As saídas de -O0 e -O2 não são bit a bit iguais, e isso é esperado: a ordem das operações em ponto flutuante muda
com a otimização. Os contadores diferem em 0,5 %. A diferença não é critério de regressão; o critério é a ausência de
erros de tempo de execução no código novo. **PASS.**

## 5. Testes com solver real da configuração final

| teste | resultado |
|---|---|
| reprodutores FROZEN M = 2/4/8 a partir do estado de falha 9623 (572,15 s) | COMPLETED 600 s nos três; 0 tangências após a banda τ ([CRITICAL_FAILURES_9621_9623_9624](CRITICAL_FAILURES_9621_9623_9624.md) §3.4) |
| continuidade da curva no estado crítico (401 pontos em p_L1, M = 2…4096) | FROZEN: salto 1 em todo M; LEGACY: 1,3e4 em M = 2 ([plots/integral_curve_continuity.png](plots/integral_curve_continuity.png)) |
| restart bit a bit de K_E | [MUSCL_BE_BDF2_RESTART_QUALIFICATION](MUSCL_BE_BDF2_RESTART_QUALIFICATION.md) §1 |
| cinco regimes, independentes, malha/passo, janelas críticas | q17 ([FIVE_REGIME_VALIDATION_MATRIX.csv](FIVE_REGIME_VALIDATION_MATRIX.csv)) |

## 6. Binário final `prims_f_r278_g`

| teste | resultado |
|---|---|
| FE2G contra FE2 (K_E, T3C11 572,15 → 600 s; nenhum evento colchetado por contração, 16 781 contrações devolvidas como falha) | todos os arquivos de dados **bit a bit IDÊNTICOS**; `run_status.txt` difere só nos contadores de memo de `alpha2gamma` |
| RKG_E_738 (parada de KE_T3C11 em 47,136 s) | 60 s COMPLETED (r278_e: 6000) |
| RKG_T3C02 (parada de KE_T3C02 em 398,96 s) | 460 s COMPLETED (r278_e: 6000) |
| regressão bit a bit LEGACY (os mesmos 8 pares R27.5/R27.7 da §1, `logs/qreg_r278g.log`, q19 22:00–22:52) | **8/8 IDENTICAL** (LQ: 6000 em 170,057 s, mesmo estado da referência). **LEGACY_REGRESSION_GATE = PASS** para o binário final |
| make test (`logs/maketest_r278g.log`) | **49/49 PASS** |
| check_all (`prims_f_r278_g_chk` sha256 `2c7f66cf1729563c…`, -O0 -fcheck=all, FPE traps, snan) no reprodutor RKG_E_738_CHK, que exercita a contração | **COMPLETED 60 s**, 96 contrações com evento, 0 devolvidas; nenhuma violação de limites nem armadilha de FPE |

## 7. Fontes finais com opt-ins ADAPTIVE e REFINE (`r278_i`, `r278_j`)

As fontes do commit final trazem dois opt-ins experimentais **não adotados**, em `junction_t1_curve_step`:

- ADAPTIVE (`r278_i`, a740dc4), reprovado: o ruído do mapa da curva fica acima da tolerância do Newton interno;
- REFINE (`r278_j`, d42b00e1), sem efeito nos reprodutores, e não resolve 97,10 s.

Detalhes em CRITICAL_FAILURES §3.6. O padrão `'FIXED'` não passa por nenhum dos dois caminhos.

| teste | resultado |
|---|---|
| FE2I (`r278_i`, FIXED) contra FE2G | dados bit a bit **IDÊNTICOS** |
| FE2J (`r278_j`, FIXED) contra FE2G | dados bit a bit **IDÊNTICOS** |
| make test das fontes finais (`logs/maketest_r278j.log`) | **49/49 PASS** |
| regressão LEGACY 8 pares com `prims_f_r278_j` | substituída pela de `prims_f_r278_k` (§8) |

As corridas da q19/q19b (K_E) usam `prims_f_r278_g`. O caminho FIXED do binário das fontes finais é bit a bit igual a
ele no FE2.

## 8. Binário final `prims_f_r278_k` (opt-in NATURAL; configuração K_R)

`prims_f_r278_k` (`e9a54648…`, commit 883eb37) acrescenta o opt-in `junction_t1_frozen_recovery` (padrão `'OFF'`;
CRITICAL_FAILURES §3.7). A configuração final K_R usa NATURAL + REFINE (§3.8).

| teste | resultado |
|---|---|
| FE2K (`r278_k`, OFF, FIXED) contra FE2G | dados bit a bit **IDÊNTICOS** (`logs/do_t18k.out`) |
| make test das fontes de `r278_k` (`logs/maketest_r278k.log`) | **49/49 PASS** |
| regressão LEGACY 8 pares com `prims_f_r278_k` (`logs/qreg_r278k.log` + `logs/qreg_r278k2.log`) | **8/8 IDENTICAL** (q22, 17:02). O par T3C02_H da q21 foi morto pelo guard na crise de disco de C: (returncode −15, sem `run_status`); refeito como QR_r278k2_T3C02_H, IDENTICAL. **LEGACY_REGRESSION_GATE = PASS** para `r278_k` |
| restart bit a bit de K_R (`rst8.sh KR_T3C02 580`, q22 03:11) | **PASS**: reinício depois do passo 9388 (t = 582,184 s) até 900 s; todas as saídas depois do passo de restart e o checkpoint.dat final **idênticos bit a bit**. O restart.dat difere em 5 bytes (`next_checkpoint_s`, agendamento da R20; MUSCL_BE_BDF2 §1.3). A janela exercita eventos FROZEN, contração, REFINE, NATURAL e passos rejeitados (MUSCL_BE_BDF2 §1.5) |

## 9. Opt-in CONTRACT (`prims_f_r278_l`, configuração separada K_S, não final)

`prims_f_r278_l` (`35b8bbbe…`, commit `f09d8ba`) acrescenta `junction_t1_event_locate` (padrão `'PLAIN'`;
CRITICAL_FAILURES §3.10). A configuração final continua K_R. K_S = K_R + CONTRACT é verificada à parte, na q23.

| teste | resultado |
|---|---|
| R07DT4_L0 (`r278_l`, PLAIN) contra R07DT4_K (`r278_k`), restart de 674,10 s | **19 arquivos de saída IDÊNTICOS**; `steps.csv` col. 1–12 idêntico |
| make test das fontes de `r278_l` (`logs/maketest_r278l.log`) | **49/49 PASS** |
| check_all (`prims_f_r278_l_chk` sha256 `9a31c6dab713f215…`, -O0 -fcheck=all, armadilhas de FPE, snan) no reprodutor R07DT4_LC_CHK (CONTRACT, 674,10 → 674,2 s) | **COMPLETED 674,2 s**, 14 contrações de localização, 0 falhas, NATURAL 18/0/18, iguais aos de -O2 (R07DT4_LC). Nenhuma violação de limites nem armadilha de FPE. Só o aviso de desempenho "array temporary" de `point_state`, que é de código pré-existente |
| regressão LEGACY 8 pares com `prims_f_r278_l` | **8/8 IDENTICAL** contra a base LEGACY da rodada (QR_c da R27.7) e contra QR_r278k_* (`logs/q23b_cmp8.log`, `tools/cmp8.sh`). Ver §9.1 |
| corridas completas KS_T4C07_N51_DT4 / _N51 / _N51_DT2 (q23b, 05:14 → 10:31) | **3/3 COMPLETED 900 s**, todas SS1 pelo classificador congelado (SS2_T4C07_CONVERGENCE §2.3). KR_T4C07_N51_DT4 parava com 9623 em 674,10 s |
| comparação por prefixo KS_ × KR_ (pré-registrada na q23) | **DIFFERS** nos três níveis. Primeira linha diferente de `steps.csv` col. 1–12: passo 625 (N51), 1227 (DT2) e 2432 (DT4), todos em t ≈ 37,8–37,9 s. É o primeiro evento em que uma fração de teste do Illinois não é avaliável e a contração encontra o cruzamento. Antes disso, as saídas são idênticas. CONTRACT, portanto, muda a trajetória já no primeiro ciclo, e K_S é uma trajetória distinta, não um prolongamento de K_R |

### 9.1 Portão da q23: FAIL 7/8 por conjunto de referência errado, não por diferença de código

A q23 chamou `qreg276.sh $BIN r278l` **sem** a lista explícita de pares. O script então usou as referências originais
da R27.4 a R27.1 (`r27x/runs/*`), e não a base LEGACY desta rodada: as corridas `r277/runs/QR_c_*` da R27.7, usadas
nos portões de `r278_e`, `r278_g` e `r278_k` (q17, q19, q22). O resultado foi 7/8 (`logs/qreg_r278l.log`):

- QR_r278l_GFH_T3C05 difere de `r274/runs/X_T3C05_GFH` só na linha 2221 de `rejected_proposals.csv`, uma proposta
  **rejeitada** em t = 41,454 s, e nos contadores e no restart.dat que dependem dela.
- A referência da R27.4 tem NaN/3623 (falha da face). Todos os binários da R27.7 e da R27.8 (`r277_c`, `r278_e`,
  `r278_g`, `r278_k`, `r278_l`) dão 31,95/NONE.
- As saídas aceitas (monitor, fields, `steps.csv` col. 1–12) são idênticas.

A diferença contra a R27.4 é anterior à R27.8: já está em QR_c_GFH_T3C05, da R27.7. Ela não vem de `r278_l`.

Discriminação, antes de qualquer corrida KS_:

- As 8 corridas QR_r278l_* comparadas com QR_c_* e com QR_r278k_*, com a mesma lista de arquivos e o mesmo filtro
  NEWDIAG de `qreg276.sh`, dão **8/8 IDENTICAL** contra as duas bases.
- check_all de `r278_l` e de `r278_g` (sNaN, armadilhas de FPE) no mesmo par (`CHK_l_chk_GFH_T3C05`,
  `CHK_g_chk_GFH_T3C05`): COMPLETED 64,70 s, sem armadilhas. As 20 saídas de dados são idênticas entre os dois
  builds. A hipótese de leitura não inicializada exposta por layout está **REFUTADA**.

A q23b (`tools/q23b.sh`) roda o passo 2 da q23 sem alteração: mesma string K_S, mesmos decks, horizontes e comparação
por prefixo. O cabeçalho da q23b registra a causa, e o portão não é repetido.

`LEGACY_REGRESSION_GATE` (`r278_l`) = **PASS** contra a base da rodada. O FAIL da q23 fica registrado: foi um erro do
script, e não da correção.
