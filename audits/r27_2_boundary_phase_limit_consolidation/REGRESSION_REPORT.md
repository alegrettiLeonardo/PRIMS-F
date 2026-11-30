# R27.2 — Relatório de regressão

`LEGACY_REGRESSION_GATE = PASS`; `NEW_VARIANT_QUALIFICATION = INCOMPLETE`.

## 1. Binários

| binário | origem | SHA-256 |
|---|---|---|
| `prims_f_r272_final` | `git archive` de `3b9d23d` (árvore limpa em `scr/`, `Makefile`) | `47c2372baaacfc801a325c9a17ea76192254e635a0e6e522e0f86dde8f7384da` |
| `prims_f_r272b` (corridas da rodada) | idem | idêntico |
| `prims_f_r272a` (ablação e testes de restart iniciais) | `abdea30` | `f19955cb…` |

O commit seguinte (`78617a2`) só altera os dois testes novos; o código do solver é o mesmo.

## 2. Gate legado (caminho padrão e opções R13–R27.1), `evidence/regression/final_summary.txt`

| bloco | resultado |
|---|---|
| padrão: 9 saídas contra a corrida original | idênticas bit a bit |
| opções R13 (ASM, CS, PW, DELTA, IJU2, MEMO, NEWTONG, SPLIT, BDF2, PICARD, COUPLED+SPLIT) | bit a bit |
| BENDIKSEN fixo, DYNAMIC_BURR, SUBCELL, LIMITED | bit a bit |
| baseline R18_SS1 N51 130 s; restart nativo Euler e BDF2 (2 + 2 pontos); recusas; BE → BDF2; ledger; restart através da saída | PASS |
| R21–R26 (ROBUST, DOE A e C, FEE_SGR, GAS_PS, T2_F, SEP, BOTH, FLUX_GAS, LCPC, BCREF_E) | linhas bit a bit |
| R26 LINEAR, R27 BRACKET, `domain_monitor` WARN na referência SS1 | idênticos ao padrão |
| R27 `domain_monitor` STOP (T3C05) | 9951 no primeiro evento, como na R27 |
| R27 D6 BDF2 + ACOUSTIC | 9623 em 28,40 s — limitação pré-existente (R21), igual à R27/R27.1 |
| testes unitários oficiais (`run_unit_tests.py`, `-O0 -fcheck=all -finit-real=snan -ffpe-trap=invalid,zero,overflow`) | **46/46 PASS** em `78617a2` (`evidence/regression/unit_tests_official.log`). A execução dentro do roteiro de regressão (em `3b9d23d`) acusou `test_gas_limit_closure` FAIL: defeito do teste (rótulo formatava uma variável antes de atribuída; sNaN numa escrita formatada), corrigido em `78617a2` |
| pytest | ver `evidence/regression/pytest.log` |

Chaves novas ausentes ⇒ nenhum resultado muda. As alterações em `module_find` e `module_boundary_conditions` para o
quase-gás puro estão guardadas por `drift_extension_active()`.

## 3. Qualificação das opções novas

| item | resultado |
|---|---|
| fechamento: `test_gas_limit_closure` (53 069) e espelho mpmath (37 000 estados) | PASS |
| contorno: `test_kinematic_reservoir` (870 339) | PASS |
| hiperbolicidade (5 configurações × 3 pressões × 139 680 estados) | todos estritamente hiperbólicos |
| restart: mesma relação (Euler e BDF2, formato 4) bit a bit; recusas; `REPLAY` | PASS (8 de 8) |
| memória não inicializada nas variantes (init A/B, R27.1) | PASS |
| depuração × release | PARTIAL (`DEBUG_RELEASE_EQUIVALENCE.md`) |
| janelas críticas com reservatório gasoso | 0/10 (esvaziamento do topo) |
| corridas desde t = 0 | 6 corridas, 1 ciclo SS1 qualificado (`SS1_SS2_SS3_READINESS.md`) |
| Jacobiano quádruplo com as relações novas | NOT_RUN |
| testes negativos (combinação sem sentido, restart incompatível) | PASS |

`NEW_VARIANT_QUALIFICATION = INCOMPLETE`: as opções estão verificadas, mas a configuração física (conexão exposta) não
atravessa o esvaziamento da célula do topo.
