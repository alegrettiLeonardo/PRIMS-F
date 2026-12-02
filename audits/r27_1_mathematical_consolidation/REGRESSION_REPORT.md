# R27.1 — Relatório de regressão

`REGRESSION_GATE = PASS` para o caminho padrão e as opções das rodadas R13–R27 (58 linhas, nenhuma falha).
As variantes novas são **experimentais**: têm teste unitário, restart bit a bit e verificação de memória não
inicializada; **não** têm reprodutibilidade entre níveis de otimização (ver § 3) nem campanha.

Fonte: `evidence/regression/summary.txt` (saída de `evidence/scripts/final271.sh`), `unit_tests.log`, `pytest.log`,
`options.txt`; `evidence/regression/vq*.log` para o § 3.

## 1. Binários

| binário | origem | SHA-256 |
|---|---|---|
| `prims_f_r271_final` | `git archive HEAD` (`df07ecc`), árvore limpa (0 arquivos modificados em `scr/`, `Makefile`) | `a4aef6a1f23dd68c653996cd40a8c0e58fe00892525c73f2bb99021781c21697` |
| `prims_f_r271b` (usado em todas as corridas da rodada) | mesmo commit | idêntico ao anterior |
| `prims_f_r271_final_check_all` | mesmo commit, `-fcheck=all` | depuração |
| `prims_f_r271_initA`, `_initB` | mesmo commit, `-O2` + `-finit-*` (A: sNaN/−999/true; B: zero/0/false) | verificação do § 3 |

## 2. Regressão do caminho padrão e das opções anteriores (binário final)

| bloco | resultado |
|---|---|
| testes unitários Fortran (depuração, `-fcheck=all`, fontes do HEAD) | **44 de 44 PASS** (43 da R27 + `test_bendiksen_variants`, 195 610 verificações) |
| pytest | 150 passed (`tests/`) + 22 passed (diagnósticos) |
| padrão: 9 saídas do solver contra a corrida original | **idênticas bit a bit** (`monitor`, `conservation`, `fields`, `boundary_conditions`, `junction_transmission`, `momentum_ledger`, `checkpoint`, `rejected_proposals`, `run_status` exceto tempos) |
| opções R13 (ASM, CS, PW, DELTA, IJU2, MEMO, NEWTONG, SPLIT, BDF2, PICARD, COUPLED+SPLIT) | bit a bit |
| BENDIKSEN fixo, DYNAMIC_BURR, SUBCELL (R17), LIMITED (R18, 500 s completos nesta rodada) | bit a bit |
| baseline R18_SS1 N51 130 s | PASS, 9 saídas bit a bit |
| restart nativo Euler (2 pontos) e BDF2 (2 pontos), recusas (truncado, opção), BE → BDF2 | PASS |
| remapeamento/ledger (2 saídas, 6 reinícios BDF2; balanço 4,2·10⁻¹² kg líquido, 4,9·10⁻¹⁴ kg gás) e restart através da saída | PASS |
| R21–R26 (ROBUST, pontos DOE A e C, FEE_SGR, GAS_PS, T2_F, SEP, BOTH, FLUX_GAS, LCPC/Cranfield, BCREF_E) | linhas bit a bit |
| R26 LINEAR e R27 BRACKET na referência SS1 (60 s) | idênticas ao padrão STEP |
| R27 `domain_monitor` WARN (solução idêntica a OFF) e STOP (fixture T3C05: 9951 no primeiro evento `FR_TRANSITION`) | como na R27 |
| R27 D6 BDF2 + ACOUSTIC, release e depuração | 9623 em 28,40 s / 28,27 s — **limitação pré-existente** do BDF2 com Δt 0,125 s (R21), igual à R27 |

A lista de itens é a mesma da regressão final da R27 (comparação linha a linha dos rótulos); a única diferença é que a
corrida LIMITED da R18 completou os 500 s (na R27 a guarda a interrompeu em 122 s).

Conclusão: **as chaves novas não alteram nenhum resultado quando ausentes** (padrão e todas as opções anteriores
idênticos bit a bit).

## 3. Verificações com as variantes ativas (novas nesta rodada)

Fixtures: reinício do último estado aceito da R26, janela de +30 s (ou +65 s para obter arquivos de restart
intermediários).

### 3.1 Restart bit a bit (arquivo de restart no meio da corrida)

| corrida | reinício | passos depois | 9 saídas + checkpoint final |
|---|---|---|---|
| controle: T3C11, conjunto R27 (fechamento padrão) | passo 1707, t = 105,08 s | 402 | **idênticos bit a bit** |
| T4C05, B1984 SMOOTH + descendente | passo 3311, t = 200,13 s | 579 | **idênticos bit a bit** |
| T4C01, B1984 VBHERM | passo 2438, t = 150,10 s | 394 | **idênticos bit a bit** |
| T3C11, BBN SMOOTH | passo 1879, t = 115,15 s | 229 | **idênticos bit a bit** |

Observações:

- `global_balance.csv` (saída opcional) difere **só** nas três colunas de resíduo acumulado (`Ml_residual_cum_kg`,
  `Mg_residual_cum_kg`, `P_residual_cum_kg_m_s`; diferença máxima 6,6·10⁻¹⁴ kg, 8,3·10⁻¹⁵ kg, 4,9·10⁻¹² kg m/s): os
  acumuladores recomeçam do zero no reinício. Ocorre igualmente com o fechamento padrão (controle): **lacuna de
  contabilidade pré-existente**, não das variantes. As demais colunas são idênticas.
- Duas formas anteriores do teste desta rodada (`vq.log`, linhas `RESTART:`; `vq2.log`, `RESTART2:`) são **nulas**:
  a primeira não encontrou arquivo intermediário (o arquivo do fixture traz a agenda de checkpoints de 60 s da R26) e
  comparou a partir do último passo; a segunda parou a corrida num instante intermediário, e o último passo foi
  cortado para `t_fim − t` = 0,062499999999999771 s em vez de 0,0625 s, mudando o estado. Os "FAIL" delas são do
  método; ficam nos logs para rastreabilidade.
- **Lacuna de contrato:** a assinatura do arquivo de restart não inclui as chaves do fechamento
  (`bendiksen_form/blend/interval/downflow`, nem `bendiksen_transition`): um estado gerado com uma variante é aceito
  por outra sem aviso. Foi isso que permitiu a ablação a partir dos fixtures da R26, e é também o viés declarado dela.
  Recomenda-se incluir as chaves na assinatura (muda a versão do formato; não feito).

### 3.2 Memória não inicializada

`initA` × `initB` (dois binários `-O2` que diferem só no valor inicial de toda variável não inicializada):

| corrida | resultado |
|---|---|
| T3C11, BBN SMOOTH | 6 saídas + checkpoint idênticos bit a bit; idênticos também ao binário de release |
| T4C05, B1984 SMOOTH + descendente | idem |
| T4C01, B1984 VBHERM | idem |

Nenhuma dependência de memória não inicializada no código das variantes nesses caminhos.

### 3.3 Depuração (`-fcheck=all`) × release

| corrida | erros de execução | passos aceitos/rejeitados release → depuração | diferença relativa do estado final (máx.; mediana em `U₃`) |
|---|---|---|---|
| controle: T3C11, conjunto R27 | 0 | 2109/9 → 2109/9 | 9,5·10⁻¹³; 9,5·10⁻¹⁵ (arredondamento) |
| T3C11, BBN SMOOTH | 0 | 2108/9 → 2110/10 | 6,0·10⁻⁴; 4,5·10⁻⁵ |
| T4C05, B1984 SMOOTH + descendente | 0 | 3300/55 → 3298/53 | 4,1·10⁻²; 6,6·10⁻⁴ |
| T4C01, B1984 VBHERM | 0 | 2268/7 → 2267/6 | 1,0·10⁻²; 2,9·10⁻⁵ |

- Nenhuma verificação de execução disparou (as 20 linhas "At line …" do stdout são os avisos "array temporary" já
  existentes; nenhum no módulo do fechamento).
- **Com as variantes, release e depuração divergem**: uma decisão de aceitar/rejeitar passo muda e as trajetórias se
  afastam até 10⁻²–10⁻⁴ em 30 s. Com o fechamento padrão, no mesmo fixture, a diferença fica no arredondamento. A
  verificação 3.2 exclui memória não inicializada; a causa provável é amplificação de arredondamento (ordem de
  avaliação diferente entre `-O0` e `-O2`) num escoamento fisicamente instável, mas **isso não foi demonstrado** e a
  maior sensibilidade das variantes em relação à rampa LINEAR não foi explicada. Conservação de massa igual nas duas
  (≤ 5·10⁻¹² kg).
- Consequência prática: resultados com as variantes não são reprodutíveis bit a bit entre compilações diferentes;
  comparações entre variantes devem usar o mesmo binário (como nesta rodada).

## 4. O que não foi feito

- Jacobiano em precisão quádrupla com as variantes; coluna `U₃` da célula 64 (continua `NOT_RUN` desde a R27).
- Teste unitário da face da junção com as variantes.
- Restart com variante em BDF2 (só Euler implícito).
- Campanha dos 41 casos (não autorizada nesta rodada).
