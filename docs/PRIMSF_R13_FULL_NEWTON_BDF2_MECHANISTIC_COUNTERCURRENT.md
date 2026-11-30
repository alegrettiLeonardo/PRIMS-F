# PRIMS-F — Rodada 13: Newton acoplado, BDF2, desempenho e contracorrente mecanicista

Rodada de 24/11/2026 — máquina `BRJGSD461043` (WSL `weg-linux`, gfortran 13.3.0, 4 núcleos).

- **Branch:** `implementation/ss1-mesh-muscl-countercurrent-20261123`; HEAD inicial `ee5aea2` (rodada 12: `422d82e`, `2287da2`, `ee5aea2`), confirmado.
- **Sem push, MR ou merge;** `main` (`f3717dd`) e PR #5 intocados.
- **Evidência bruta:** `RES/r13` (`RES = ~/Documentos/PRIMS-F-ss1-mesh-results-20261123`); cópias leves em [evidence/r13/](../validation/diagnostics/ss1_mesh_20261123/evidence/r13/).
- **`AGENTS.md`:** não existe nesta worktree nem na raiz do repositório. As regras seguidas são as do prompt da rodada e do [CODEX_HANDOFF_STATE.md](CODEX_HANDOFF_STATE.md).

**Não mudou:** EOS, propriedades, geometria, contornos, equações dos fechamentos, recusas constitutivas (inclusive `CHEXAL_DOMAIN` 1071), `tol_res = 1e-10` e o comportamento padrão (byte-idêntico, §11).

**Opções novas (todas opt-in):**

| Opção | Valores | O que faz | Seção |
|---|---|---|---|
| `roe_path_quadrature` | `GAUSS` (default) \| `SPLIT` | localiza as trocas de regime do fechamento estratificado no caminho de Roe e integra cada trecho suave; a dissipação passa a ser contínua nos estados | §4 |
| `newton_jacobian` | … \| `COUPLED` | J_full = J_lag + (∂R/∂D)(∂D/∂U); requer `dissipation_mode='FULLY_IMPLICIT'` | §4 |
| `time_scheme` | `BE` (default) \| `BDF2` | BDF2 de passo variável; 1º passo, reinícios e trocas H4↔H7 em Euler implícito | §5 |
| `bdf2_dissipation` | `EXTRAPOLATED` (default) \| `OLD` | estado em que a dissipação congelada é avaliada com BDF2 | §5 |
| `closure_geometry_cache` | `OFF` (default) \| `MEMO` \| `NEWTON` | reuso da inversão α → γ do estratificado (`MEMO`: resultado bit a bit igual) | §6 |
| `junction_seal_unqualified_riser` | `.false.` (default) | só exploração: deixa a junção selada rodar com um fechamento de riser para o qual ela **não** foi qualificada | §7 |

**Diagnósticos novos (somente escrita):** `PRIMS_PICARD_TRACE_OUT`, `PRIMS_PICARD_OPERATOR_OUT`.
**Ferramentas novas:** `preflight.py`, `run_preflight.sh`, `test_preflight.py`, `picard_operator.py`, `delta_pressure_chain_check.py`, `countercurrent_mechanistic.py`, `muscl_equilibrium_flow.py`.
**Checkpoint com `DELTA`:** ganha uma 7ª coluna (palavra baixa de U₁); `initial_u_file` aceita uma 4ª coluna.

## Resumo

| Item | Status | Resultado em uma linha |
|---|---|---|
| P0.4 Preflight e manifesto | **PASS** | Nenhuma corrida nova sem manifesto: 87 manifestos, 16 testes, um aborto real evitou uma corrida sem estado inicial. |
| P0.1 `DELTA` e `PRESSURE` | **PASS** | `DELTA` é armazenamento compensado de U₁, **não** δρ_l (rótulo da rodada 12 corrigido). O checkpoint não gravava a palavra baixa: corrigido; restart bit a bit. N401 reproduzido (592/33 passos, 2428 iterações). |
| P0.3 Picard em 53,05 s | **PASS** | Não é perda de contração (ρ(B) = 0,065). É troca de ramo: Re_g cruza 2000 numa face e a quadratura de nós fixos faz a dissipação saltar 4,4 %. O salto prevê o Δt do colapso (6,8e-8 s) sem parâmetro livre. |
| P0.2 Newton acoplado | **PASS** | Com a quadratura por trechos (`SPLIT`) e a matriz acoplada, ‖R_full‖ ≤ 1e-10 em todos os passos até a recusa, **ao custo do esquema congelado**. Sem `SPLIT`, nenhuma matriz passa de 53,05 s. |
| P1.1 BDF2 | **PASS** com redução de ordem | Ordem 2 em trecho suave; erro 63–72× menor que Euler pelo mesmo custo. BDF2 puro **falhou** em N401 (não preserva positividade); com recuo para Euler nesses passos, N51–N401 completam. |
| P1.2 Custo da junção | **PASS**, meta de 5× não atingida | 54 % da CPU era uma bisseção repetida com o mesmo argumento. Cache de chave exata: **2,1×** com resultado bit a bit igual; N401 em 451 s. |
| P1.3 Contracorrente mecanicista | **BLOCKED** (validação) | A recusa ocorre em j_l → 0⁻ com a mistura ainda subindo. O fechamento separado B tem duas raízes longe do estado e não serve ali. A via com base primária é a lei de bolhas em j; a junção selada não está qualificada para ela. |
| P1.4 MUSCL com vazão | protótipo **PASS**; solver **NOT_IMPLEMENTED** | A "estagnação" era troca de sinal do erro; ordem assintótica 2. Reconstrução `MEQ` preserva o equilíbrio com vazão e atrito a O(h⁴). |
| P2 Convergência | **PASS** (1º intervalo) | Com o erro temporal removido: Δp → 42,9 kPa, T → 37,8 s; erro em N401 ≈ 0,1 %. A extrapolação da rodada 12 (43,5 kPa; 38,3 s) estava alta. |
| P2 Ciclos e Baliño | **BLOCKED** | Todas as corridas param na recusa 1071 logo depois do 2º SEAL. Não há ciclo-limite. |
| Regressões | **PASS** | Default byte-idêntico; 31/31 Fortran, 123 Python, 8/8 CLI, 6/6 decks, 16/16 preflight. |

## 1. P0.4 — Preflight e manifesto obrigatórios

### 1.1 O que foi implementado

`preflight.py` não executa nada. Ele deriva o deck, pergunta ao **solver** o que ele lê (`PRIMS_PARSE_ONLY_OUT`) e compara com o pretendido. `run_preflight.sh` é o único lançador desta rodada: preflight → verificação de novo logo antes do lançamento → corrida vigiada → manifesto copiado para a pasta da corrida.

**O manifesto JSON (`DECKS/<id>.manifest.json`) contém:**
- identificador da execução e identificador único (`id-UTC-hash do deck-hash do binário`);
- SHA Git, branch, estado do código-fonte (limpo/sujo, hash do `git diff`);
- sha256 e tamanho do binário; compilador gravado no binário; bibliotecas BLAS/LAPACK/gfortran realmente ligadas (`ldd`); host, plataforma, núcleos, variáveis de threads e todas as `PRIMS_*`;
- sha256 do deck, do deck-base e de cada arquivo de entrada (estado inicial, com o JSON irmão da perturbação quando existe);
- **todos** os parâmetros como o solver os lê, mais um resumo (malha, Δt, tolerâncias, opções, checkpoint);
- diretório de saída exclusivo.

**Aborta, sem deixar deck nem manifesto `PASS`, quando:**

| Situação | Status |
|---|---|
| diretório de saída, deck ou manifesto já existem | 4 |
| campo duplicado no corpo do deck-base, ou override repetido | 5 |
| pretendido ≠ efetivo; chave pedida que o solver não ecoa; chave **não** pedida que o solver lê diferente do corpo | 6 |
| arquivo de entrada inexistente | 7 |
| na verificação pré-lançamento: binário, deck ou entrada mudaram, ou a saída passou a existir | 8 |

`out_dir` e `regime` são sempre postos pelo preflight; passá-los à mão é erro (2).

### 1.2 Testes

`test_preflight.py`: **16/16**. Um solver falso ecoa o corpo do deck e pode alterar ou omitir uma chave, para exercitar cada aborto sem o binário real.

| Caso pedido | Teste |
|---|---|
| decks derivados | deck derivado de deck derivado: vale o último override, não o da linha de proveniência |
| comentários de proveniência | um valor que só aparece em comentário nunca é efetivo |
| restart | entrada ausente aborta; entrada presente é hasheada com o JSON irmão; entrada alterada depois do preflight é detectada |
| campos duplicados | no deck-base e nos overrides |
| divergência | chave alterada, chave omitida e chave não pedida alterada |
| sobrescrita | saída, deck ou manifesto preexistentes |
| solver real | modo *parse-only* com o binário da rodada (`PRIMS_BIN`) |

### 1.3 Uso nesta rodada

- **Todas as corridas novas passaram pelo preflight:** 87 manifestos `PASS` em `RES/r13/decks`.
- **O aborto funcionou em uso real:** a corrida `BEN_N51_dt0.125` dependia de um estado inicial que não chegou a ser gerado; o preflight recusou (7) e nada foi lançado.
- **Parada operacional:** `run_guarded.py` interrompe a corrida que não avança `MIN_ADVANCE_S` de tempo simulado em `WINDOW_S` de relógio (`COST_STAGNATION`). Nesta rodada: 1e-2 s em 600–900 s nas campanhas; 1e-4 s em 120–240 s nas fixtures. Quatro fixtures travadas foram paradas assim, com o motivo gravado em `GUARD_STATUS.json`.
- **Auditoria retrospectiva 57/57 da rodada 12:** preservada sem alteração (`evidence/r12/deck_audit`).

**Gate P0.4: PASS.**

## 2. P0.1 — O que `DELTA` e `PRESSURE` são de fato

### 2.1 `u1_storage='DELTA'`: representação compensada de U₁, não δρ_l

**Correção de nomenclatura.** A rodada 12 chamou a opção de "incremento δρ". O que está implementado é outra coisa:

- A incógnita continua sendo o vetor conservativo (U₁, U₂, U₃), com U₁ = (1 − α_g) ρ_l.
- U₁ é **guardado** como hi + lo, com \|lo\| ≤ ulp(hi)/2. Não há estado de referência nem mudança de variável.
- O incremento de Newton δ é somado por um *two-sum*: s = fl(lo + δ); (hi, lo) ← two-sum(hi, s).
  - O *two-sum* de hi com s é exato (Knuth).
  - A soma s = fl(lo + δ) é **arredondada**, na escala de lo: erro ≤ ulp(s)/2, isto é, 1e-16 do incremento. Dizer "sem erro" para a operação inteira, como fez a rodada 12, é impreciso.

**δU₁ ≠ δρ_l em geral:**

δU₁ = (1 − α) δρ_l − ρ_l δα − δρ_l δα.

| α | δα | δρ_l | δU₁ | δU₁/δρ_l |
|---|---|---|---|---|
| 1e-22 (célula do H7) | 0 | 1e-16 | 1,000000e-16 | 1,000000 |
| 1e-6 | 1e-16 | 0 | −1,00009e-16 | — (ρ_l não mudou) |
| 0,01 | 1e-16 | 1e-16 | −1,009e-18 | −0,0101 |
| 0,45 | 1e-12 | 1e-16 | −1,000035e-12 | −10 000 |

Nas células quase só líquido do H7 (α ~ 1e-22) os dois coincidem a 22 dígitos, e daí veio o rótulo. Fora delas não coincidem. **Uma formulação em δρ_l ou δp como incógnita não foi implementada: NOT_IMPLEMENTED.**

### 2.2 Onde a palavra baixa entra e onde não entra

| Entra | Não entra |
|---|---|
| atualização de Newton e busca em linha | fluxos de contorno (usam hi) |
| R₁ = (hi − hi_old) + (lo − lo_old) + Δt(…) | nós do caminho de Roe e `prepare_dissipation` |
| pressão: b = ((a − hi) − lo) − q | estados perturbados das diferenças finitas |
| salto ΔU₁ do termo dissipativo | inventário de massa dos monitores (soma só hi) |
| estados-base T1 da junção e estado intermediário U_M | |

- **EOS:** inalterada. Só a ordem das subtrações em b muda, e só com a opção.
- **Jacobianos:** inalterados. A incógnita é a mesma; a matriz montada continua sendo a derivada do mesmo resíduo.
- **Conservação discreta:** a forma em fluxo não muda. A grandeza conservada pelo resíduo é hi + lo. O monitor soma só hi: diferença ≤ N·ulp/2 (1e-16 relativo), dentro do fechamento já medido (≤ 8,8e-15).
- **Contornos:** usam hi. Efeito limitado por ulp(U₁)·\|∂p/∂U₁\|; nas células de contorno (α ≥ 0,005) isso é ≈ 4e-9 Pa.
- **Limites de fase:** α → 0 é onde a opção ajuda; α → 1 dá U₁ → 0 e lo irrelevante. Nenhuma recusa nova.

### 2.3 Verificação contra referência de 60 dígitos (`delta_pressure_chain_check.py`)

| Teste | Resultado |
|---|---|
| A1: 500 atualizações de (hi, lo), 200 casos | erro da soma guardada: **0,000 ulp(U₁)**; \|lo\| ≤ 0,499 ulp. Em dupla simples o erro chegaria a ≈ 250 ulp |
| A3: pressão recuperada, U₂ = 0 | 2,44e-12 → 6,5e-16 (**3780×**) |
| A3: U₂ = 2,7e-22 | 2,45e-12 → 9,8e-16 (2509×) |
| A3: U₂ = 1e-6 | 1,59e-12 → 2,0e-15 (779×) |
| A3: U₂ = 1,5e-3 (bifásico) | 8,8e-13 nos dois (sem efeito, como esperado) |

O ganho de 3628× da rodada 12 (medido com o driver Fortran) é reproduzido por este teste independente em Python: 2509–3780×.

### 2.4 Checkpoint e restart

- **Defeito achado:** o checkpoint da rodada 12 não gravava lo. Um restart perdia até ulp/2 de U₁ por célula.
- **Correção (só com a opção):** 7ª coluna no `checkpoint.dat`; `ckpt_to_u.py` a repassa; `initial_u_file` aceita a 4ª coluna (em todas as linhas ou em nenhuma; \|lo\| > ulp(U₁) é erro).
- **Teste** (`RS2_*`; N51, passo fixo de 0,125 s; `restart_test.json`): corrida contínua de 264 passos contra 240 passos + restart + 24 passos. O restart acontece em t = 30 s, **com a junção selada (H7)**.

| Restart | Checkpoint final contra a corrida contínua | Δp na base |
|---|---|---|
| com a palavra baixa (4 colunas) | **bit a bit idêntico** (0 de 102 células diferem; U₁, U₂, U₃ e lo) | 0 |
| sem a palavra baixa (3 colunas) | as 102 células diferem; relativo ≤ 1e-14 | 5,8e-11 Pa |

- O restart não repõe o passo corrente nem o histórico de passos: o teste usa passo fixo e um número de passos (`max_iter`), não um tempo final, para que as duas sequências de passos sejam as mesmas.

### 2.5 `junction_seal_ijac_u2='PRESSURE'`: regra da cadeia

Com a troca de variáveis independentes (U₁, U₂, U₃) → (p, U₂, U₃):

∂F/∂U₂\|_(U₁,U₃) = ∂F/∂U₂\|_(p,U₃) + (∂F/∂p)·(∂p/∂U₂)\|_(U₁,U₃).

Verificada a 60 dígitos para F₃ = U₃²/(U₁ + U₂) + π_P p:

| U₂ | ∂F/∂U₂ a p fixo | (∂F/∂p)(∂p/∂U₂) | erro da identidade | quociente com passo relativo 1e-7·U₂ | quociente com passo `PRESSURE` |
|---|---|---|---|---|---|
| 2,7e-22 | 3,9e-4 | 3,096e+9 | 1e-61 | **erro 100 %** (Δp = 3,5e-7 ulp(p)) | erro 9,8e-8 |
| 1e-12 | 3,9e-4 | 3,096e+9 | 0 | erro 2,2e-4 | 1,0e-7 |
| 1,5e-3 | 1,9e-3 | 7,48e+5 | 4e-49 | 7,7e-8 | 1,7e-6 |

- **Mecanismo:** quase toda a derivada passa pela pressão, e ∂p/∂U₂ é enorme em célula quase só líquido. Um passo relativo a U₂ = 2,7e-22 muda p em 3,5e-7 ulp: o quociente dá zero. O passo escalado pela pressão (h = 1e-7·p/\|∂p/∂U₂\|, para a frente) resolve a diferença.
- Isso explica a coluna com erro 3,0e-3 medida na rodada 12 e sua queda para 2,9e-6.
- O passo `PRESSURE` só é melhor quando U₂ é minúsculo; em célula bifásica ele é pior (1,7e-6 contra 7,7e-8). O código usa o **maior** dos dois passos, o que cobre os dois casos.

### 2.6 Benchmark N401 reproduzido

Mesmo deck, mesmo binário da rodada 12 (`00a1045f…`), agora com manifesto (`BENCH_N401_DELTA_r12bin`):

| Medida | Rodada 12 | Reprodução |
|---|---|---|
| passos aceitos / rejeitados | 592 / 33 | **592 / 33** |
| iterações de Newton | 2428 | **2428** |
| término | 65,3938 s, 1071 | **65,3938 s**, 1071 |
| CPU | 962 s | 1195 s |

Contagens e término idênticos. A CPU é 24 % maior porque a máquina rodava de 5 a 7 processos nos 4 núcleos; o tempo não é comparável, as contagens são. Com o binário desta rodada e o cache do §6 (`BENCH_N401_DELTA_MEMO`): 592 / 33, 2428 iterações, mesmo término, **451 s**.

**Gate P0.1: PASS** para consistência, conservação, restart e reprodução; a formulação em δρ_l/δp segue NOT_IMPLEMENTED.

## 3. P0.3 — Por que o Picard deixa de contrair em 53,05 s

Estado congelado: `Uold` da última rejeição do `PICARD` da rodada 12 (t = 53,0511 s). A campanha de 45 mil segundos **não** foi repetida; todas as medidas abaixo custam segundos.

### 3.1 O que se observa: um ciclo de período 2

`PRIMS_PICARD_TRACE_OUT`, Δt = 1e-3 s, 108 atualizações da dissipação:

| Iteração | ‖R_lag‖ antes | ‖R_full‖ depois | variação relativa de D | face | Re_g − 2000 à esquerda / à direita |
|---|---|---|---|---|---|
| ímpar | 2,2e-12 | **1,460e-6** | 4,36 % | células 49\|50 do oleoduto | −1,987 / +12,99 |
| par | 1,5e-12 | **1,469e-6** | 4,55 % | a mesma | −2,192 / +12,91 |

- Os dois valores se alternam **exatamente** por 108 iterações. Não há decaimento nem crescimento.
- O problema com D congelada converge sempre (1e-12). O que não fecha é R(U; D(U)).
- Só 10 faces mudam; a que domina fica duas células a montante da junção, onde **o número de Reynolds do gás cruza 2000 entre as duas células da face**.

### 3.2 A matriz de iteração onde ela existe

Para U^{m+1} = Φ(U^m), R(U^{m+1}; D(U^m)) = 0:

B = −J_lag⁻¹ (∂R/∂D)(∂D/∂U) = −J_lag⁻¹ G.

`PRIMS_PICARD_OPERATOR_OUT` grava J_lag (blocos) e G (diferença para a frente, só a dissipação vê o estado perturbado). Como R = U − U_old + Δt·(…), J_lag = I + Δt·L e G = Δt·G₁; `picard_operator.py` reavalia B para qualquer Δt.

**G depende do passo da diferença, e isso é o diagnóstico:**

| Passo relativo h | maiores colunas de G₁ | ρ(B), Δt = 0,125 s |
|---|---|---|
| 1e-5 | 1,4e6 (células do riser) | 1,3 |
| 1e-6 | 1,4e6 nas células 49 e 50, componente U₂ | 12,2 |
| 1e-7 | **1,4e7** nas células 49 e 50, componente U₂ | 122 |

Duas colunas crescem como 1/h: são um **salto**, não uma derivada. Uma perturbação de 1e-7 em U₂ já troca o ramo. O estado está *em cima* da superfície de troca.

Separando G(h) = G_s + K/h com os dois passos menores:

| Δt (s) | ρ(B) parte suave | ‖B_s‖₂ | cond₂ dos autovetores | ρ(B) em t = 0 (referência) |
|---|---|---|---|---|
| 0,5 | 0,065 | 1,4e4 | 1,9e8 | 0,019 |
| 0,125 | **0,065** | 1,4e4 | 3,1e7 | 0,018 |
| 0,0125 | 0,067 | 1,1e4 | 8,0e7 | 0,012 |
| 1e-3 | 0,038 | 1,6e3 | 4,5e7 | 7,0e-4 |

- **A parte diferenciável contrai:** ρ(B) = 0,065 < 1 em todo Δt. Não há perda de contração local.
- **B é fortemente não normal** (‖B‖₂ ~ 1e4 com ρ = 0,065): há crescimento transitório, mas ele não impede a convergência assintótica.
- cond₂(J_lag) = 2,3e11 em Δt = 0,125 s (5e1 em Δt = 6,8e-8 s): mau condicionamento do sistema linear, sem relação com o ciclo.

### 3.3 O salto explica o Δt do colapso, sem parâmetro livre

- Parte de salto: resíduo escalado de **3,4647e-2 por unidade de Δt adimensional**, na equação de massa de gás da célula 49.
- Previsão em Δt = 1e-3 s: 3,4647e-2 × 4,224e-5 = **1,464e-6**. Medido no traço: 1,460e-6 / 1,469e-6.
- Para o salto caber em `tol_res` = 1e-10: Δt < 1e-10/3,4647e-2 × ω_t = **6,8e-8 s**. Colapso observado na rodada 12: 4,6e-8 a 7,6e-8 s.

### 3.4 Origem do salto

- A matriz de Roe é ∫₀¹ ∂F/∂U ds por **Gauss–Legendre de 3 nós fixos** (`quad_points = 3`).
- O fechamento estratificado é só C⁰ nas trocas do fator de Fanning (Re = 2000, 2300). Logo ∂F/∂U é descontínua no caminho.
- Quando um nó de Gauss atravessa Re_g = 2000, D = \|A\| salta 4,4 %. O primeiro nó fica em s = 0,113; o cruzamento estimado por interpolação linear de Re_g fica em s ≈ 0,13–0,15.
- A integral exata de uma função descontínua é contínua nos extremos. **Quem introduz o salto é a quadratura de nós fixos**, não o modelo.

### 3.5 Classificação

| Hipótese | Veredito | Evidência |
|---|---|---|
| perda de contração local | **não** | ρ(B) = 0,065 na parte suave |
| troca de ramo | **sim** | Re_g cruza 2000 na face; colunas de G ∝ 1/h; ciclo de período 2 |
| erro de linearização | não | o problema interno converge a 1e-12 a cada iteração |
| falha de globalização | não | não há busca em linha na atualização de D; reduzir Δt só esconde o salto sob a tolerância |

- **Relaxação e Anderson não foram testados.** Eles não removem um salto: o resíduo completo é descontínuo no estado, e não há ponto fixo com ‖R_full‖ ≤ tol enquanto Δt·(taxa do salto) > tol. O remédio é tornar D contínua (§4).
- O `FULLY_IMPLICIT` legado trava no mesmo estado: estagna em 7,1e-8 com Δt = 1,25e-4 s (≈ metade do salto de 1,8e-7), como um Newton sobre um resíduo descontínuo.
- O esquema `LAGGED` atravessa o estado sem notar (21 passos, 0 rejeições): com D congelada por passo, o salto vira um erro O(Δt) no passo seguinte, não uma inconsistência dentro do passo.

**Gate P0.3: PASS.** Mecanismo identificado e quantificado; a previsão do Δt de colapso e a do resíduo em Δt = 1e-3 s batem com o medido a 1 %.

## 4. P0.2 — Newton totalmente acoplado

### 4.1 As duas equações e a matriz

- Resíduo com dissipação congelada (referência, default): R_lag(U; D_k) = 0, D_k = D(U^n).
- Resíduo completo: R_full(U) = R(U; D(U)) = 0.

Numa face regular o fluxo é F̂ = ½(F_L + F_R) − ½ D (U_R − U_L), com D = |A_Roe(U_L, U_R)|. Logo

J_full = J_lag + (∂R/∂D)(∂D/∂U),  com  ∂F̂/∂U_k|_extra = −½ (∂D/∂U_k)(U_R − U_L).

- J_lag = ½(A ± D) por face, mais fontes e contornos: é a matriz montada da rodada 11, exata para R_lag.
- O termo extra tem a mesma banda tridiagonal por blocos: D de uma face só depende das duas células vizinhas.
- **Fontes:** não dependem de D. **Junção H4/H7:** o fluxo F\* não usa D; seu Jacobiano implícito (teorema da função implícita) já é a derivada completa. O termo extra é zero nessa face.

### 4.2 Implementação (`newton_jacobian='COUPLED'`, com `dissipation_mode='FULLY_IMPLICIT'`)

- O resíduo é o do `FULLY_IMPLICIT` legado, sem alteração: D avaliada no iterado.
- A matriz é J_lag analítica **mais** −½ [D(U + h e_k) − D(U)]/h · ΔU, por diferença para a frente de D sozinha, 6 colunas por face.
  - Só D é diferenciada numericamente; ½(A ± D) continua analítico. O ruído da diferença atinge um termo pequeno.
  - **Passo admissível:** relativo 1e-7 com pisos; para U₂, pelo menos uma variação de pressão de 1e-7·p (mesma regra do `PRESSURE`, §2.5). Massa de gás nunca é decrementada. Com isso o caso U₂ ~ 1e-22 do H7, que derrubava o Jacobiano por diferenças do legado (2070), tem passo resolúvel.
- **Não analiticidade:** D = R|Λ|R⁻¹ tem uma quina onde um autovalor troca de sinal. A diferença para a frente devolve uma derivada lateral, isto é, um elemento do Jacobiano generalizado; o método é um Newton semissuave ali. Passo complexo não é usado em D.
- **Mudanças de ramo do fechamento:** tratadas na quadratura (§4.3), não na matriz.
- Newton–Krylov com J_lag como precondicionador **não foi implementado**: a matriz acoplada cabe na mesma banda e o solver direto existente serve. NOT_IMPLEMENTED, sem necessidade demonstrada.

### 4.3 Sem dissipação contínua não há raiz: `roe_path_quadrature='SPLIT'`

O §3 mostrou que, com a quadratura de nós fixos, R_full é **descontínuo** no estado. Nenhuma matriz resolve isso: o problema não tem solução com ‖R_full‖ ≤ tol naquele Δt.

`SPLIT` calcula a mesma integral ∫₀¹ ∂F/∂U ds de outra forma:

1. avalia nos dois extremos os cinco indicadores de regime do fechamento estratificado (Re_g − 2000, Re_g − 2300, Re_l − 2000, Re_l − 2200, Re_l − 2300), os mesmos da curva PIECEWISE;
2. para cada indicador que troca de sinal, localiza o cruzamento por bisseção (até 60 passos);
3. integra cada trecho suave com a mesma regra de Gauss e soma com os comprimentos.

- A integral de uma função contínua por trechos é contínua nos extremos; a regra por trechos herda isso. D deixa de saltar.
- Só vale para o fechamento estratificado (oleoduto). No riser (Chexal) a regra é a de sempre. **Trocas de ramo do Chexal não são tratadas: NOT_VERIFIED.**
- Detecta um cruzamento por indicador (sinais dos extremos). Dois cruzamentos do mesmo indicador no mesmo caminho passariam despercebidos.
- Custo: duas recuperações de primitivas a mais por face; a bisseção só roda nas faces que contêm uma troca.

### 4.4 Estado congelado de 53,05 s (todas até +0,2 s; `RES/r13/runs/FX_*`, `*_STALL`)

| Estratégia | Quadratura | Resultado | Passos ac./rej. | Newton | CPU (s) |
|---|---|---|---|---|---|
| `LAGGED` + `ASSEMBLED` | GAUSS | completa | 21 / 0 | 42 | 36 |
| `PICARD` | GAUSS | **travada** (ciclo de período 2) | 0 | — | parada pelo vigia |
| `FULLY_IMPLICIT` legado | GAUSS | **travada** (estagna em 7,1e-8) | 0 | — | parada pelo vigia |
| `FULLY_IMPLICIT` + `COUPLED` | GAUSS | **travada** | 0 | — | parada pelo vigia |
| `LAGGED` + `ASSEMBLED` | SPLIT | completa | 21 / 0 | 42 | 39 |
| **`FULLY_IMPLICIT` + `COUPLED`** | **SPLIT** | **completa, ‖R_full‖ ≤ 1,1e-11** | **21 / 0** | **46** | **66** |
| `PICARD` | SPLIT | completa | 21 / 0 | 314 | 247 |
| `FULLY_IMPLICIT` legado | SPLIT | completa | 60 / 0 | 355 | 182 |

- **O que destrava é a quadratura, não a matriz:** com GAUSS as três estratégias de resíduo completo travam; com SPLIT as três passam.
- **Entre as que passam, o Newton acoplado é o mais barato:** 46 iterações contra 314 (Picard) e 355 (legado). O Picard não é mais perseguido.

### 4.5 Campanha N51 até a recusa (Δt_max = 0,125 s, `DELTA`)

`RES/r13/runs/C2_*`; mesmo binário e mesmo cache (`MEMO`) nas três últimas linhas.

| Estratégia | 1º SEAL (s) | PEN | BLOW | 2º SEAL | T (s) | Δp (kPa) | Passos ac./rej. | Newton | CPU (s) | ‖R_full‖ dos estados aceitos |
|---|---|---|---|---|---|---|---|---|---|---|
| `LAGGED`, GAUSS (rodada 12, sem cache) | 28,705 | 35,43 | 57,06 | 64,077 | 35,372 | 39,002 | 547 / 25 | 1728 | 596 | 4e-5 … 2e-2 |
| `LAGGED`, SPLIT | 28,705 | 35,43 | 57,06 | 64,077 | 35,372 | 39,002 | 547 / 25 | 1737 | 348 | mediana 2,2e-3; máx. 9,2e-2 |
| **`COUPLED`, SPLIT** | 28,725 | 35,43 | 57,06 | 64,078 | 35,354 | 38,966 | **545 / 25** | **1755** | **338** | **≤ 9,8e-11 nos 545 passos** |
| `PICARD`, SPLIT | 28,725 | 35,43 | 57,06 | 64,078 | 35,354 | 39,019 | 569 / 32 | 8465 | 2000 | ≤ 9,97e-11 nos 569 passos |

- **O Newton acoplado passa por 53,05 s sem reduzir o passo** e vai até a recusa constitutiva (64,49 s), com o resíduo completo abaixo de `tol_res` em todos os passos.
- **Custo igual ao do esquema congelado:** 338 s e 1755 iterações contra 348 s e 1737. O Picard custa 6× mais.
- **`SPLIT` não altera o esquema congelado até uma troca ser cruzada:** monitores bit a bit iguais de 0 a 45 s; ≤ 0,12 Pa depois.
- **Acoplado × congelado:** ≤ 9,6 Pa (0–28 s), ≤ 41 Pa (28–45 s), ≤ 44 Pa (45–64 s); 1º SEAL 0,02 s mais tarde; Δp 0,04 kPa menor. É o mesmo ≈ 0,1 % medido na rodada 12.
- **Admissibilidade e conservação:** nenhuma recusa nova; balanço de massa ≤ 6,8e-13 kg (líquido) e ≤ 2,2e-16 kg (gás) nas quatro.
- **Término:** todas param na recusa 1071 do Chexal (célula 93/94). As corridas acopladas gravam o código 2076 porque uma amostra da diferença de D também cai no domínio recusado; as propostas daquele passo são recusadas com 1071.

Malhas mais finas (`C3_*`):

| Corrida | Passos ac./rej. | Newton | CPU (s) | ‖R_full‖ aceito, máx. | Eventos contra o congelado |
|---|---|---|---|---|---|
| N201, Euler, acoplado | 585 / 36 | 2117 | 609 | 9,98e-11 | SEAL 28,165 (28,162); 2º SEAL 64,897 (64,897); Δp 40,938 (40,919) kPa |
| N101, BDF2, acoplado | 552 / 25 | 1831 | 401 | 9,84e-11 | iguais aos do BDF2 congelado a 0,001 s; Δp 42,204 (42,202) kPa |

**Gate P0.2: PASS.** Resíduo completo ≤ `tol_res` = 1e-10 em todos os passos aceitos, de t = 0 até a recusa constitutiva, em N51 e N201 (Euler) e em N51 e N101 (BDF2), sem relaxar tolerância nem trocar equação. O esquema congelado continua sendo o default e a referência.
- **Condição:** exige `roe_path_quadrature='SPLIT'`. A matriz acoplada sozinha não basta.
- **Não coberto:** N401 com o acoplado (não rodado); trocas de ramo do Chexal no caminho de Roe; Newton–Krylov.

## 5. P1.1 — BDF2 experimental (`time_scheme='BDF2'`)

### 5.1 Resíduo, Jacobiano e balanços

Com r = Δt_n/Δt_{n−1}:

(1/Δt_n) [ (1+2r)/(1+r) U^{n+1} − (1+r) U^n + r²/(1+r) U^{n−1} ] + L_h(U^{n+1}) = 0.

Multiplicando por Δt_n (1+r)/(1+2r):

U^{n+1} − U^n − γ (U^n − U^{n−1}) + Δt_ef L_h(U^{n+1}) = 0,  γ = r²/(1+2r),  Δt_ef = Δt_n (1+r)/(1+2r).

- **É a mesma forma do Euler implícito** com passo efetivo Δt_ef e um termo conhecido γ(U^n − U^{n−1}). A montagem não muda: recebe Δt_ef e o incremento de histórico.
- **Jacobiano:** I + Δt_ef ∂L_h/∂U, isto é, a matriz do Euler com Δt_ef. Nada novo a derivar; vale para `ASSEMBLED` e `COUPLED`.
- **Passo constante** (r = 1): γ = 1/3, Δt_ef = 2Δt/3, a forma (3U^{n+1} − 4U^n + U^{n−1})/(2Δt).
- **Balanço conservativo:** somando em células, M^{n+1} − M^n = Δt_ef Φ^{n+1} + γ (M^n − M^{n−1}). O incremento de massa de um passo é uma recursão no fluxo: I^{n+1} = Δt_ef Φ^{n+1} + γ I^n. Os integrais de entrada, saída e base dos monitores usam essa recursão nos passos BDF2; nos passos de Euler valem as expressões antigas, inalteradas.
- **`DELTA`:** o incremento de histórico de U₁ é γ[(hi^n − hi^{n−1}) + (lo^n − lo^{n−1})], formado por diferenças, sem perder a palavra baixa.

### 5.2 Regras implementadas

| Assunto | Regra |
|---|---|
| inicialização do histórico | 1º passo em Euler implícito com o mesmo Δt (erro local O(Δt²), ordem global 2 preservada) |
| passo variável | controlador inalterado; r ≤ 2 imposto (zero-estabilidade exige r < 1 + √2) |
| rejeição | o passo é repetido com Δt menor; r, γ e Δt_ef são recalculados; o histórico não muda |
| restart | o checkpoint não guarda U^{n−1}: o 1º passo depois do restart é de Euler. **Um restart BDF2 não é bit a bit contínuo.** |
| eventos H4 ↔ H7 | mudança de configuração da junção num passo aceito reinicia o histórico: o passo seguinte é de Euler |
| dissipação congelada | `EXTRAPOLATED`: D em U^n + r(U^n − U^{n−1}), 2ª ordem; se esse estado for inadmissível, D em U^n naquele passo (contado em `run_status.txt`) |
| dissipação implícita | `COUPLED` + `SPLIT`: D no iterado |
| admissibilidade | os mesmos limites de U₁, U₂ > 0 na atualização de Newton. BDF2 não preserva positividade por construção; nenhum corte foi acrescentado |
| recusas | BDF2 exige `LINE_SEARCH` e recusa `single_phase_mode='REDUCED'` |

**Sobre a ordem através de eventos:** o SEAL e a PEN são trocas de configuração, não suaves. O esquema reinicia com um passo de Euler em cada troca (4 por intervalo). A ordem 2 vale **entre** eventos; o instante do evento é localizado com resolução de um passo aceito, e seu erro é O(Δt). Não se afirma ordem 2 para os instantes dos eventos.

### 5.3 Ordem temporal em trecho suave (N51, 0–10 s, passo fixo, sem eventos)

Erro da pressão na base do riser em t = 10 s contra BDF2 acoplado com Δt = 1/64 s (as duas referências BDF2 de Δt = 1/64 s diferem 6e-4 Pa entre si). `RES/r13/runs/OT_*`.

| Esquema | Δt = 0,5 | 0,25 | 0,125 | 0,0625 | 0,03125 | ordem (últimos pares) |
|---|---|---|---|---|---|---|
| Euler, dissipação congelada | −17,12 | −10,24 | −5,262 | −2,598 | −1,279 | 1,02 / 1,02 |
| Euler, acoplado | −16,36 | −9,94 | −5,137 | −2,543 | −1,253 | 1,01 / 1,02 |
| BDF2, dissipação em U^n (`OLD`) | −0,271 | −0,400 | −0,176 | −0,070 | −0,029 | 1,33 / 1,27 |
| **BDF2, dissipação extrapolada** | +0,213 | −0,205 | −0,084 | −0,024 | −0,0056 | **1,81 / 2,08** |
| **BDF2, acoplado** | +0,278 | −0,178 | −0,074 | −0,020 | −0,0040 | **1,89 / 2,29** |

(erros em Pa; a ordem do BDF2 acoplado no último par já sente a referência.)

- **Ordem 2 confirmada** para BDF2 com dissipação extrapolada ou implícita. Com Δt ≥ 0,25 s o erro ainda troca de sinal: regime pré-assintótico.
- **Com a dissipação em U^n a ordem cai para ≈ 1,3:** o atraso de primeira ordem de D contamina o esquema. Por isso `EXTRAPOLATED` é o default da opção.
- **Mesmo custo por passo:** Euler e BDF2 fazem as mesmas iterações de Newton (181 em Δt = 0,125 s; 640 em 0,03125 s) e gastam a mesma CPU (30 s; 115 s).
- **Erro para custo igual (Δt = 0,125 s):** 5,26 Pa → 0,084 Pa (extrapolada) ou 0,074 Pa (acoplado): **63 a 72× menor**.
- **Custo para erro igual:** BDF2 com Δt = 0,5 s (10 s de CPU, erro 0,21 Pa) é mais exato que Euler com Δt = 0,03125 s (116 s de CPU, erro 1,28 Pa).
- **Conservação:** fechamento do balanço de massa com a recursão do BDF2 ≤ 9,2e-14 kg (líquido) e ≤ 1,1e-16 kg (gás), o mesmo nível do Euler.
- 80 passos BDF2 + 1 de Euler em Δt = 0,125 s; nenhum recuo da dissipação extrapolada.

### 5.4 SS1 com eventos

**BDF2 puro falhou em N401.** Na primeira campanha (`T2_BDF2EXT_N401_dt0.125`), 0,8 s depois do 1º SEAL (t = 28,70 s) a busca em linha estagnou num resíduo de 1,36e-7 e o passo colapsou para 3e-8 s.

- **Causa:** BDF2 não preserva positividade. Numa célula que esvazia de gás sob o H7, o termo de histórico γ(U₂^n − U₂^{n−1}) é negativo e maior que U₂^n: a equação pede massa de gás negativa. O limitador da atualização impede, e o resíduo não fecha. A extrapolação linear já era inadmissível em 46 passos daquela corrida.
- **Regra acrescentada — redução de ordem, não corte:**
  1. se U^n + r(U^n − U^{n−1}) tem massa de fase ≤ 0 em alguma célula, **aquele passo** é dado em Euler implícito;
  2. uma tentativa BDF2 rejeitada é repetida em Euler implícito.
  Nenhum estado é alterado, nenhum piso é imposto; o esquema troca de ordem como os códigos BDF de ordem variável.
- A regra não muda corridas sem eventos: a ordem temporal refeita com o binário final é bit a bit igual (§11).

Com a regra (`T3_*`, `C3_*`; tabelas de eventos no §9):

| Malha | Passos BDF2 / Euler | Reinícios por evento | por positividade | por rejeição | Fim |
|---|---|---|---|---|---|
| N51 | 536 / 13 | 3 | 0 | 10 | 64,83 s: 1071 |
| N101 | 540 / 13 | 3 | 0 | 10 | 65,37 s: 1071 |
| N201 | 546 / 36 | 3 | 19 | 14 | 65,64 s: 1071 |
| **N401** | **497 / 82** | 5 | **68** | 11 | **65,76 s: 1071** |

- **A fração de passos de Euler cresce com a malha** (2 % em N51, 14 % em N401): células menores esvaziam mais depressa. Em N401 o esquema é de 2ª ordem em 86 % dos passos.
- **Dissipação extrapolada × acoplada:** mesmos eventos a 0,001 s e Δp a 0,003 kPa (N51 e N101). A extrapolação basta; o acoplado não muda o resultado.
- **Compatibilidade:** `DELTA` (todas as corridas), Newton acoplado (N51, N101), T1/H4/H7 (todas). Localização de eventos: resolução de um passo aceito, como no Euler.
- **Restart:** não testado além da regra do §5.2 (1º passo em Euler).

**Gate P1.1: PASS, com a qualificação da redução de ordem.**
- Ordem 2 onde é aplicável (trecho suave) e ≈ 2 nas medidas do intervalo com eventos (§9.2).
- Conservação e estabilidade verificadas; erro 33–72× menor pelo mesmo custo.
- **Admissibilidade:** o BDF2 puro não a garante e falhou; a opção só é utilizável com o recuo para Euler, que está sempre ligado.

## 6. P1.2 — Onde vão os 96 % de CPU da junção

### 6.1 Perfil antes de mexer no código

`gprof` (binário `-O2 -pg -fno-inline`), N51 com as opções das campanhas, 0–36 s (H4 e H7). Frações **inclusivas** do tempo amostrado. `RES/r13/p12/PROF_N51_H4H7/gprof.txt`.

| Rotina | Papel | % inclusivo | Chamadas |
|---|---|---|---|
| `point_state` | estado de célula ou de traço | 92,9 | 19,3 M |
| `compute_primitive_variables` | raiz do escorregamento (u_l, u_g) | 70,0 | 19,4 M |
| `lei_fechamento…` | uma avaliação do fechamento | 67,9 | 157,8 M |
| `drelequilocal_pipe_comp` | equilíbrio local do estratificado | 62,1 | 147,9 M |
| **`alpha2gamma`** | inversão α → γ (ângulo molhado) por bisseção | **54,3** | 148,1 M |
| `dlei_fechamento…` | derivada do fechamento | 22,0 | 14,5 M |
| `prepare_dissipation` | D congelada no início do passo | 13,3 | 623 |
| `chexal_recover_velocities` | lado do riser | 6,5 | 14,6 M |
| `calculate_roe_matrix` | quadratura de Roe | 0,5 | 31 000 |
| `solve_block_tridiagonal_3x3` | álgebra linear global | 0,0 | 778 |

Decomposição pedida:

| Categoria | Achado |
|---|---|
| avaliações constitutivas | **dominam**: ≈ 68 % no fechamento estratificado, ≈ 7 % no Chexal |
| curvas acústica e cinemática | são quem chama: 6900 `point_state` por solução da face (2787 soluções) |
| Jacobiano implícito do selo | por diferenças sobre as curvas; multiplica as avaliações acima |
| sistemas locais, quadraturas | desprezíveis diante das avaliações que disparam |
| Newton global, busca em linha | o sistema tridiagonal não aparece (0,0 %) |
| **avaliações repetidas** | **97,5 % das chamadas de `alpha2gamma` repetem o α da chamada anterior** |

- A pressão, e portanto α, depende só de (U₁, U₂). A raiz do escorregamento itera em (u_l, u_g) com α fixo, e a cada iteração refazia uma bisseção de 43 passos para o mesmo α.
- Ressalva do método: `-pg -fno-inline` cobra a chamada de funções minúsculas (`fvgamma`, `nan`); as frações de folhas triviais ficam infladas. O ganho real foi medido com o binário normal (§6.3).

### 6.2 O que foi feito (`closure_geometry_cache`)

| Valor | O que faz | Validade |
|---|---|---|
| `OFF` (default) | bisseção a cada chamada | — |
| `MEMO` | devolve o último γ quando α **e** a tolerância são bit a bit iguais aos da chamada anterior; senão, a mesma bisseção | a chave é exata: nunca reutiliza resultado de outro α. O código não tem região OpenMP; o cache é estado do único *thread* |
| `NEWTON` | `MEMO` + Newton com intervalo de confinamento, convergido a 4 ulp, com bisseção quando o passo sai do intervalo | γ difere do `OFF` por, no máximo, a tolerância da bisseção (1e-13) |

Nada mais foi alterado: tolerâncias, fluxo, continuidade H4/H7 e Rankine–Hugoniot são os mesmos, porque `MEMO` devolve os mesmos bits.

### 6.3 Benchmark (mesmo binário, mesmo deck, mesmo hardware, 1 thread, as três corridas simultâneas)

N51, 0–36 s, opções das campanhas (`BM_N51_T36_*`):

| `closure_geometry_cache` | CPU total (s) | CPU na junção (s) | Passos | Newton | Resultado |
|---|---|---|---|---|---|
| `OFF` | 311,5 | 297,4 | 310 / 0 | 778 | referência |
| `MEMO` | **145,7 (2,14×)** | 141,2 | 310 / 0 | 778 | **bit a bit igual** em 8 arquivos (monitor, campos, conservação, junção, *ledger*, checkpoint, propostas rejeitadas, contornos) |
| `NEWTON` | **136,7 (2,28×)** | 132,6 | 310 / 0 | 779 | max \|Δp\| = 4,4e-7 Pa |

- Acertos do cache: 144,4 M de 148,1 M chamadas (97,5 %).
- **N401 até a recusa** (`BENCH_N401_DELTA_*`): `OFF` com o binário da rodada 12, 962 s (1195 s hoje, com a máquina carregada); `MEMO`, **451 s**, mesmos 592 / 33 passos e 2428 iterações, mesmo término; `NEWTON`, 413 s (587 / 33, 2389 iterações, término em 65,391 s). As corridas `OFF` e `MEMO` de N401 não foram simultâneas: a razão de ≈ 2,1–2,6× é indicativa; a de N51 acima é a medida limpa.
- **Meta de 5× local: não atingida.** O ganho medido é 2,1–2,3× global. O que resta está na quantidade de avaliações (6900 estados por solução da face), isto é, no Jacobiano implícito do selo por diferenças. Um Jacobiano analítico das curvas **não foi feito: NOT_IMPLEMENTED.**
- *Warm-start* das raízes e quadratura adaptativa não foram tentados.

**Gate P1.2: PASS** (redução reproduzível de CPU com resultado idêntico); a meta de 5× fica em aberto.

## 7. P1.3 — Contracorrente inclinada: formulação mecanicista e o que os dados permitem

### 7.1 Onde exatamente o Chexal recusa

Último estado aceito das três malhas, na célula da recusa (`fields.csv`):

| Malha | t (s) | θ da horizontal | α | p (kPa) | j_l (m/s) | j_g (m/s) |
|---|---|---|---|---|---|---|
| N51 | 64,49 | 72,8° | 0,429 | 222,8 | 0,0000 | 0,444 |
| N201 (Δt 0,0625) | 65,45 | 73,7° | 0,456 | 219,0 | 0,0000 | 0,501 |
| N401 | 65,39 | 73,5° | 0,450 | 219,9 | 0,0000 | 0,488 |

- **A recusa ocorre no instante em que o líquido do topo do riser para e começa a voltar** (j_l → 0⁻), com o gás ainda subindo a ≈ 1,0–1,1 m/s e α ≈ 0,43–0,46. Nenhuma célula tinha u_l < 0 no último estado aceito.
- **A velocidade da mistura continua para cima:** j = j_l + j_g ≈ +0,44 a +0,50 m/s. O que muda de sinal é só j_l.
- Com α ≈ 0,45 e gás a 1 m/s, o padrão esperado é intermitente (golfadas/agitado), não um filme separado.

### 7.2 B — equilíbrio do movimento relativo (escoamento separado)

Balanços de quantidade de movimento das fases, permanentes e desenvolvidos, ao longo de s (para cima, θ da horizontal):

- gás: −A_g dp/ds − τ_wg S_g − τ_i S_i − ρ_g A_g g sen θ = 0;
- líquido: −A_l dp/ds − τ_wl S_l + τ_i S_i − ρ_l A_l g sen θ = 0.

Dividindo pelas áreas e subtraindo, o gradiente de pressão sai:

𝒞(α, u_g, u_l, θ, D, p) = τ_wg S_g/A_g − τ_wl S_l/A_l + τ_i S_i (1/A_l + 1/A_g) − (ρ_l − ρ_g) g sen θ = 0,

com τ_wk = f_k ρ_k u_k|u_k|/2, τ_i = f_i ρ_g (u_g − u_l)|u_g − u_l|/2 e a geometria estratificada do tubo.

- **Compatibilidade com a mistura:** a soma dos dois balanços é o balanço da mistura; nela τ_i se cancela e sobra τ_wl S_l + τ_wg S_g. 𝒞 é a combinação independente (a diferença). Não há equação nem força duplicada, **desde que** o atrito de parede da equação da mistura seja o mesmo τ_wl S_l + τ_wg S_g do fechamento. É o que o fechamento `STRATIFIED` do oleoduto já faz.
- **Dissipação:** τ_wl u_l S_l + τ_wg u_g S_g + τ_i (u_g − u_l) S_i ≥ 0 termo a termo, por construção.
- **Limites monofásicos:** α → 1 dá filme fino (raiz superior abaixo); α → 0 exige j_g → 0.
- **Escalas:** na raiz de filme, o tempo de relaxação é ρ_l|u_l|A_l/(|τ_wl|S_l) = 0,02–0,4 s e o comprimento de desenvolvimento 0,003–1,4 m. São pequenos diante do intervalo SS1 (≈ 38 s) e do riser. **A hipótese de equilíbrio local seria adequada, se o padrão fosse separado.**

**Raízes no estado da recusa** (`countercurrent_mechanistic.py`; f_i = f_g, parede lisa, D = 52,5 mm, θ = 72,75°, j_g = 0,4435 m/s):

| j_l (m/s) | raízes α de B | A (Bendiksen) | estado (Chexal em j_l = 0⁺) |
|---|---|---|---|
| 0 | 0,0146 | 0,502 | 0,429 |
| −1e-3 | 0,0146 e 0,9983 (u_l = −0,58 m/s) | 0,502 | — |
| −0,01 | 0,0146 e 0,9926 (u_l = −1,35 m/s) | 0,509 | — |
| −0,1 | 0,0147 e 0,9650 (u_l = −2,86 m/s) | 0,580 | — |

- **Existência e unicidade:** em contracorrente há **sempre duas raízes** — um filme fino e rápido (α ≈ 0,97–0,999) e uma camada espessa sustentada pelo gás (α ≈ 0,015). Em j_l = 0 só a segunda existe. O resultado concorda com a literatura do modelo de dois fluidos (duas soluções de *holdup* em contracorrente; Barmak et al. 2016). Um fechamento algébrico B precisa de uma regra de seleção de raiz.
- **Dobra:** as duas raízes só se fundem em j_g ≈ 93–102 m/s (√j_g\* + √j_l\* = 2,6–3,1). Os dados de *flooding* dão somas da ordem de 1. **Com interface lisa (f_i = f_g) o modelo não prevê o *flooding*:** o atrito interfacial ondulado, que é o que governa o fenômeno, tem de vir de dados.
- **Compatibilidade com o Chexal no domínio comum:** nenhuma. O estado tem α = 0,43; as raízes de B ficam em 0,015 e 0,99. Trocar de fechamento em j_l = 0 imporia um salto de ordem 1 em α.

**Conclusão sobre B:** a formulação é consistente (equações, forças, dissipação, escalas), mas **o padrão separado não é o do estado onde o solver para**. B não é o fechamento dessa transição. Não foi implementado no solver.

### 7.3 A — *drift-flux* contínuo em j_l = 0

- A lei de translação de bolhas longas, u_g = C_d j + U_d, depende da velocidade da **mistura** j, não do sinal de j_l. Em j_l = 0⁻ com j > 0 nada nela é singular.
- É a relação do riser do modelo de referência do SS1: Bendiksen (1984) na forma de Baliño, Burr & Nemoto (2010), eqs. 32–36. **Ela já existe no código** (`closure_riser = 2`).
- No estado da recusa ela dá α = 0,502 contra 0,429 do Chexal: 17 % a mais de vazio, não um salto de ordem 1.
- **A recusa 1071 é um limite do domínio da correlação Chexal–Lellouche de 1992** (contracorrente só em tubo vertical; a catenária não tem trecho vertical), não uma singularidade física do escoamento. Ela foi preservada.

### 7.4 Dados: o que existe e o que falta

| Fonte | D | Inclinação | O que mede | Serve para |
|---|---|---|---|---|
| Ghiaasiaan et al. (1995) | 19 mm | 0–60° | regimes e **fração de vazio** em contracorrente | forma funcional; D longe de 52,5 mm |
| Deendarlianto et al. (2005) | 16 mm | 30–60° | **espessura de filme** no início do *flooding* | tensão interfacial de filme; D longe |
| Ousaka et al. (2006) | vários, pequenos | inclinado | velocidade de *flooding* | limite de admissibilidade |
| Barnea, Ben Yoseph & Taitel (1986) | não confirmado pela busca | 1–90° | *flooding* | limite de admissibilidade |
| tese UGM; OSTI 5116550 | 50–51 mm | inclinado | *flooding* (CCFL) | limite de admissibilidade perto de 52,5 mm |
| Bendiksen (1984) | 19–50 mm (a confirmar na fonte) | −30° a 90° | **velocidade de bolhas longas** | escorregamento do padrão intermitente |
| Bhagwat & Ghajar (2014) | — | todas | *drift-flux* **cocorrente** | não cobre contracorrente |

- **CCFL delimita, não fecha:** ele diz até onde existe contracorrente permanente; não dá α dentro do envelope.
- **Lacuna:** fração de vazio ou velocidade de fase, ar–água, D ≈ 50 mm, 10–30° da vertical, com j_l ≤ 0 pequeno e j > 0. A busca desta rodada não achou esse conjunto. Detalhes dos artigos (diâmetros de Barnea 1986 e de Bendiksen 1984) vêm de resumos e de memória, **não** da leitura das fontes: NOT_VERIFIED.
- **Nenhum parâmetro foi calibrado.** Nenhum ajuste a período ou amplitude de Baliño foi feito.

### 7.5 Exploração com o fechamento do modelo de referência

Para testar a via A sem tocar no Chexal, o SS1 de N51 foi rodado com `closure_riser = 2` (Bendiksen/Baliño) e a numérica das campanhas.

- A junção selada só está qualificada para o par estratificado + Chexal, e o solver recusa qualquer outro. A corrida usou a opção exploratória `junction_seal_unqualified_riser=.true.`, criada para isso e gravada no contrato como NOT_VERIFIED.
- Estado inicial: estacionário discreto recalculado com o riser Bendiksen, mais a mesma semente de 250 Pa (`SS_BEN_N51`, `U_BEN_N51_dp250`).
- **Resultado:** um SEAL em 51,47 s e **falha em 56,82 s com status 3621, na face da junção** (mapa do selo), não no fechamento do riser. Nenhuma célula chegou a u_l < 0.
- **Leitura:** a corrida não chega à reversão do líquido; ela para antes, na junção, que não foi construída nem qualificada para esse fechamento. Nada se conclui sobre ciclos. **NOT_VERIFIED.**
- O trabalho que falta é requalificar T1/H4/H7 (curvas cinemática e acústica, limite α → 0, Jacobiano implícito) com um riser *drift-flux*.

**Gate P1.3: BLOCKED** para a validação constitutiva independente. Entregues: a formulação B com domínio, raízes, dissipação e escalas; a demonstração de que B separado não descreve o estado da recusa; e a identificação da via A (lei de bolhas em j), que tem base primária mas não foi qualificada com a junção selada.

## 8. P1.4 — MUSCL com equilíbrio e vazão (protótipo isolado)

### 8.1 Origem da "estagnação em 5e-7"

A hipótese natural — erro da referência — foi testada e **descartada**: a saída densa RK45 usada na rodada 12 e uma DOP853 diferem 6,4e-12.

A causa é outra (`RES/r13/p14/mhr_error_sign.json`; todos os Newton convergidos a ≤ 1e-12):

| N | erro L1 de ρ (MHR/mc) | média com sinal |
|---|---|---|
| 50 | 3,06e-5 | +3,06e-5 |
| 100 | 4,50e-6 | +4,50e-6 |
| 200 | 2,38e-7 | **−2,38e-7** |
| 400 | 5,78e-7 | −5,78e-7 |
| 800 | 2,65e-8 | −2,65e-8 |
| 1600 | 6,68e-9 | −6,68e-9 |

- **O erro troca de sinal entre N = 100 e N = 200.** Dois termos de sinais opostos se cancelam perto de N = 200; a sequência 4,5e-6 → 2,4e-7 → 5,8e-7 parece estagnar, mas é a passagem pelo zero.
- **A ordem assintótica é 2:** de N = 800 para 1600 o erro cai 3,97× (ordem 1,99). A rodada 12 parou em N = 400, dentro da região de cancelamento.
- Norma: L1 da densidade, adimensional, contra a solução exata da EDO estacionária. Não havia problema de escala.
- Em N = 25 o Newton do protótipo não convergiu (60 iterações, resíduo 4e-4): aquele ponto da rodada 12 não era um estado estacionário discreto.

### 8.2 Reconstrução compatível com o equilíbrio com vazão e atrito (`MEQ`)

Para dF(U₀)/ds = S_grav(U₀) + S_atrito(U₀), com m = m₀ e dρ/ds = f(ρ, m₀, s):

- **Perfil de equilíbrio local:** em cada célula, a EDO estacionária que passa por (s_i, ρ_i) com m = m_i, integrada por um passo RK4 até as faces (±h/2) e até os vizinhos (±h).
- **Reconstrução do desvio:** d_j = ρ_j − ρ_eq,i(s_j); inclinação limitada σ_i = lim(−d_{i−1}, d_{i+1}); estados de face ρ_i^± = ρ_eq,i(s_i ± h/2) ± σ_i/2. m é reconstruído com sua própria inclinação limitada.
- **Fonte:** [F₂(U_eq,i⁺) − F₂(U_eq,i⁻)]/h, a diferença de fluxo do perfil de equilíbrio. Gravidade e atrito entram juntos, pela EDO; não há fonte pontual separada.
- **Tolerância fundamentada:** um estado estacionário contínuo deixa resíduo O(h⁴) (erro dos meios passos RK4), duas ordens além do esquema.

| Teste (m₀ = 0,3; catenária do SS1) | FO | MHR/mc | **MEQ/mc** |
|---|---|---|---|
| resíduo do estado exato, N = 25 → 400 | 2,2e-2 → 1,9e-3 | 8,2e-5 → 2,8e-7 | **2,5e-7 → 2,0e-12** |
| ordem desse resíduo | 0,99 | 2,00 | **4,02** |
| erro L1 do estado estacionário discreto, N = 400 | 3,0e-4 | 5,8e-7 | **1,2e-13** |
| ordem do erro | 1,02 | 2 (assintótica, §8.1) | **4,01** |
| uniformidade do fluxo de massa, max \|m − m₀\| | 2,8e-2 | 2,5e-4 | 1,5e-7 |

- **Ordem espacial 2 fora do equilíbrio:** truncamento do `MEQ` num estado suave não estacionário, contra o operador analítico: ordem 1,97–1,99 (mc) e 1,94–1,95 (van Leer).
- **Conservação:** forma em fluxo; a massa é conservada por telescopagem, como no esquema de 1ª ordem.
- **Positividade:** não garantida por construção; os testes não a violaram.
- **Jacobiano implícito e limitadores:** o Newton do protótipo (Jacobiano por diferenças) converge com van Leer e minmod em 9–27 iterações num passo transiente; com `mc` e CFL ≈ 1,9 **não converge** (resíduo 1,5e-7 em 40 iterações). A não diferenciabilidade do limitador é o obstáculo de um MUSCL implícito, não o equilíbrio.

### 8.3 Situação

- **Integração no PRIMS-F: NOT_IMPLEMENTED.** O caminho implícito continua recusando `use_muscl`; Roe de 1ª ordem é o padrão; nenhum SS1 usou MUSCL.
- Compatibilidade com BDF2, `DELTA` e T1/H4/H7: **NOT_VERIFIED** (não há implementação a testar).
- O que falta antes de integrar: o perfil de equilíbrio local para o sistema de três equações com o fechamento estratificado e com o Chexal; um limitador diferenciável ou um tratamento semissuave; e a face da junção.

**Gate P1.4: NOT_VERIFIED** no solver. No protótipo: origem da estagnação identificada, equilíbrio com vazão preservado a O(h⁴) e ordem 2 fora dele.

## 9. P2 — SS1: convergência do 1º intervalo; ciclos BLOCKED

### 9.1 Série de malha com o erro temporal removido (BDF2, `DELTA`, Δt_max = 0,125 s)

`RES/r13/runs/T3_*`; SEAL = estimativa refinada; T = do 1º ao último SEAL; Δp = excursão da pressão na base do riser entre eles.

| Malha | 1º SEAL (s) | PEN (s) | último SEAL (s) | T (s) | Δp na base (kPa) | Passos ac./rej. | CPU (s) | Término |
|---|---|---|---|---|---|---|---|---|
| N51 | 28,049 | 36,06 | 64,567 | 36,518 | 40,970 | 549 / 25 | 323 | 64,828 s: 1071 |
| N101 | 27,843 | 35,81 | 65,145 | 37,302 | 42,202 | 553 / 25 | 326 | 65,371 s: 1071 |
| N201 | 27,818 | 35,53 | 65,427 | 37,609 | 42,676 | 582 / 33 | 412 | 65,642 s: 1071 |
| N401 | 27,841 | 35,41 | 65,546 | 37,705 | 42,801 | 579 / 32 | 478 | 65,762 s: 1071 |

| Grandeza | Diferenças sucessivas | Razões |
|---|---|---|
| Δp (kPa) | 1,232 / 0,474 / 0,125 | 2,6 / 3,8 |
| T (s) | 0,784 / 0,307 / 0,096 | 2,6 / 3,2 |

- **Estimativa do limite de malha** (Aitken nas três últimas): Δp ≈ **42,85 kPa**, T ≈ **37,75 s**; 1º SEAL ≈ 27,83 s (não monótono na 2ª casa).
- **Erro restante em N401:** ≈ 0,05 kPa (0,1 %) em Δp e ≈ 0,05 s em T. Com Euler na mesma malha e no mesmo Δt o erro era ≈ 1,6 kPa.
- **Correção da rodada 12:** a extrapolação "indicativa" de lá (1º SEAL 27,4 s; T 38,3 s; Δp 43,5 kPa) superestimou o efeito do passo de tempo nas malhas finas. Com o erro temporal medido diretamente, os limites são 27,8 s, 37,8 s e 42,9 kPa. A rodada 12 já avisava que os valores não eram convergidos; estes são melhores, e continuam sendo do **transiente de partida**.

### 9.2 Passo de tempo (BDF2)

| Caso | 1º SEAL (s) | T (s) | Δp (kPa) | Passos | CPU (s) |
|---|---|---|---|---|---|
| N51, Δt 0,25 | 28,089 | 36,485 | 40,760 | 292 / 26 | 239 |
| N51, Δt 0,125 | 28,049 | 36,518 | 40,970 | 549 / 25 | 323 |
| N51, Δt 0,0625 | 28,039 | 36,527 | 41,013 | 1064 / 24 | 549 |
| N101, Δt 0,125 | 27,843 | 37,302 | 42,202 | 553 / 25 | 326 |
| N101, Δt 0,0625 | 27,818 | 37,326 | 42,249 | 1074 / 25 | 537 |

- N51: diferenças de Δp 0,210 / 0,043 kPa (razão 4,9); de T 0,033 / 0,009 s (razão 3,7); do 1º SEAL 0,040 / 0,010 s (razão 4,0). **Ordem ≈ 2 mesmo com os quatro eventos no caminho.**
- De Δt = 0,125 para 0,0625 s o resultado muda 0,04–0,05 kPa e 0,01–0,02 s: o erro temporal em Δt = 0,125 s já está abaixo do erro de malha de N401.
- **Euler × BDF2 em N51, Δt = 0,125 s:** Δp 39,00 → 40,97 kPa, contra o limite temporal ≈ 41,03 kPa. O erro cai de 2,0 para 0,06 kPa (**≈ 33×**), com menos CPU (596 s da rodada 12 sem cache; 323 s agora, com o cache do §6).
- O limite Δt → 0 que a série de Euler da rodada 12 extrapolava para N51 (Δp 40,99 kPa; T 36,53 s; 1º SEAL 28,03 s) é o que o BDF2 entrega em Δt = 0,125 s (40,97; 36,52; 28,05).

### 9.3 Esquemas comparados

| Comparação pedida | Feito? | Onde |
|---|---|---|
| Euler + Roe | sim (rodada 12, `DLT_*`) | §9.1, §9.2 |
| BDF2 + Roe | sim, N51–N401 | §9.1 |
| BDF2 + MUSCL | **não**: MUSCL não está integrado | §8 |
| Newton lagged × acoplado | sim, N51 e N201 (Euler); N51 e N101 (BDF2) | §4.5, §5.4 |

### 9.4 Um re-selo curto só em N401 com BDF2

- Em N401 com BDF2, 2,2 s depois da PEN o fluxo de gás na junção cai a zero de novo: **SEAL em 37,58 s, PEN em 38,51 s** (0,92 s selado). Nas outras malhas e no Euler de N401 isso não acontece.
- No Euler de N401 o mesmo vale de G_g\* existe, mas não chega a zero: mínimo de 0,011 kg m⁻² s⁻¹ na mesma janela.
- É outro **evento de limiar**, do mesmo tipo do 1º SEAL com Δt = 0,5 s (rodada 12, P0.3): com menos amortecimento numérico o vale fica mais fundo e toca o zero.
- Efeito nas medidas do intervalo: pequeno (T e Δp de N401 seguem a tendência da série). Mas **a sequência de eventos ainda não é robusta à discretização**. Se o re-selo é do modelo contínuo ou não: NOT_VERIFIED (pediria N801 ou Δt menor em N401).

### 9.5 Conservação

- **Massa** (max \|balanço\| em `monitor.csv`): líquido ≤ 7,4e-13 kg; gás ≤ 2,4e-15 kg, em todas as corridas BDF2 e acopladas. Com BDF2 o balanço usa a recursão do §5.1.
- **Resíduo aceito:** ≤ 9,98e-11 em todos os passos de todas as corridas (`steps.csv`).

### 9.6 Ciclos e comparação experimental: **BLOCKED**

- **Todas as corridas, com qualquer esquema, terminam na recusa constitutiva `CHEXAL_DOMAIN` 1071**, 0,2–0,4 s depois do último SEAL (64,5–65,8 s). Newton acoplado, BDF2 e `SPLIT` não mudam isso, nem deveriam: a recusa é do fechamento.
- Há um intervalo SEAL → SEAL por corrida, que parte do estacionário perturbado. **Não há ciclo-limite, nem T_k nem Δp_k de ciclos sucessivos para calcular.**
- **Comparação com Baliño, Burr & Nemoto (2010) e Wordsworth (T_exp = 85,6 s; Δp_exp = 0,51 bar na base do riser): não feita.** T ≈ 37,8 s e Δp ≈ 42,9 kPa são do transiente de partida; a diferença para os valores experimentais **não** mede erro de modelo.
- Separação pedida de erros: o **erro numérico** do 1º intervalo está agora quantificado (≈ 0,1 % em Δp). A **incerteza experimental** e a **discrepância de modelagem** só podem ser avaliadas com um ciclo-limite, que depende do fechamento do riser depois da reversão do líquido (§7).

## 10. Visualização

Tudo em [evidence/r13/viz/](../validation/diagnostics/ss1_mesh_20261123/evidence/r13/viz/). Campos do modelo 1D, valores de célula; **nenhuma figura é CFD 3D.** Cada figura traz unidades e, onde cabe, o último estado válido e o motivo do término.

| Arquivo | Conteúdo |
|---|---|
| `newton/timeseries_*.png` | `LAGGED` (GAUSS e SPLIT), acoplado e Picard, N51; e `LAGGED` × acoplado em N201: pressões, fluxos na junção, α na saída, inventários, H4/H7, eventos |
| `bdf2/timeseries_*.png` | Euler × BDF2: N51 (três Δt), N101, N201 |
| `n401/timeseries_*.png` | Euler × BDF2 em N401 (mostra o re-selo do §9.4) |
| `n401/spacetime_N401_BDF2_alpha_*.png`, `…_p_*.png` | mapas espaço–tempo de α_g e de p |
| `velocity/spacetime_N401_BDF2_ul.png`, `…_ug.png` | mapas espaço–tempo de u_l (escala divergente centrada em zero) e de u_g |
| `velocity/reversal_N401_BDF2.png` | aproximação da reversão do líquido: perfis de j_l e de α no riser nos últimos instantes (j_l → 0 no topo em 65,76 s) |
| `n401/ss1_3d_N401_BDF2_alpha.mp4`, `.gif` e 12 quadros PNG | oleoduto–riser em 3D com o campo 1D de α (raio exagerado, escala vertical ×2, escrito em cada quadro) |
| `ben/…`, `velocity/…_N51_BENDIKSEN_*.png` | corrida exploratória com o riser Bendiksen (NOT_VERIFIED) |
| `countercurrent_mechanistic.png` | raízes dos fechamentos A e B no estado da recusa e a dobra de B |

- A "visualização da contracorrente" é a da **aproximação** dela: nenhum estado aceito tem u_l < 0 (a recusa vem antes). O mapa de u_l não tem região negativa, e isso está dito no título do painel de reversão.
- Figuras conferidas: mapa de u_l e painel de reversão de N401.

## 11. Regressões

`RES/r13/tools_final_regr13.sh` → `evidence/r13/env_final/summary.txt`. Binário final `545a4e73…` (= o das campanhas BDF2 e das corridas `C3_*`).

| Verificação | Resultado |
|---|---|
| build *release* / `check_all` (debug, limites, armadilhas de ponto flutuante) | rc = 0 / rc = 0 |
| `make test` (Fortran: T2, Bhagwat, T1, Roe, Jacobianos, Rankine–Hugoniot, checkpoints…) | **31/31** |
| Python (`unittest`) | **123**, OK |
| `test_make_deck.py` / `test_preflight.py` | **6/6** / **16/16** |
| CLI | **8/8** |
| default (N51, 0–20 s) contra `cf746ef` | **byte-idêntico**: monitor, conservação, campos, contornos, junção, *ledger*, checkpoint, propostas rejeitadas, passos e contrato |
| `ASSEMBLED`, `COMPLEX_STEP`, `PIECEWISE`, `DELTA`, `PRESSURE`, `PICARD` | monitor **bit a bit** igual às corridas da rodada 12 |
| `closure_geometry_cache='MEMO'` | **bit a bit** igual ao default em 6 arquivos |
| `closure_geometry_cache='NEWTON'` | max \|Δp\| = 3,3e-9 Pa |
| `roe_path_quadrature='SPLIT'` | max \|Δp\| = 7,2e-4 Pa |
| `COUPLED` + `SPLIT` | 0,75 Pa (outro esquema: resíduo completo) |
| `time_scheme='BDF2'` | 21 Pa (outro esquema) |
| ordem temporal refeita com o binário final | monitor **bit a bit** igual ao do binário intermediário |

**Ressalva sobre binários:** o código não estava commitado durante a rodada. Os 87 manifestos registram o SHA `ee5aea2` com a fonte suja e o hash do `git diff`, e 9 binários diferentes aparecem (estágios do desenvolvimento). As corridas `C2_*`, `BM_*`, `BENCH_*` e `OT_*` usaram binários intermediários (`782b4cf2…`, `e81e9404…`); as diferenças para o final são a opção exploratória do §7.5 e a redução de ordem do BDF2 (§5.4), que não atuam nelas. Isso foi verificado para o default e para uma corrida de ordem temporal, **não** corrida por corrida.

## 12. Matriz de status

| Item | Gate | Status | Evidência |
|---|---|---|---|
| P0.1 | `DELTA`: transformação, conservação, EOS, Jacobianos, limites, contornos | **PASS** | `p01/delta_pressure_chain.json`, §2 |
| P0.1 | checkpoint e restart com `DELTA` | **PASS** (defeito achado e corrigido; restart bit a bit) | `p01/restart_test.json` |
| P0.1 | `PRESSURE`: regra da cadeia contra referência de alta precisão | **PASS** | `p01/delta_pressure_chain.json` |
| P0.1 | benchmark N401 reproduzido | **PASS** (contagens e término idênticos) | `runs/BENCH_N401_*` |
| P0.1 | formulação com δρ_l ou δp como incógnita | **NOT_IMPLEMENTED** | §2.1 |
| P0.2 | resíduo completo ≤ 1e-10, sem relaxar nem trocar equações | **PASS** em N51 e N201 (Euler), N51 e N101 (BDF2), até a recusa constitutiva | `campaign_summary*.json`, `runs/C2_CPL_N51`, `C3_*` |
| P0.2 | estado congelado de 53,05 s | **PASS** com `SPLIT`; **FAIL** com a quadratura legada (qualquer matriz) | `runs/FX_*` |
| P0.2 | Newton–Krylov com J_lag de precondicionador | **NOT_IMPLEMENTED** | §4.2 |
| P0.2 | trocas de ramo do Chexal no caminho de Roe | **NOT_VERIFIED** | §4.3 |
| P0.3 | mecanismo da não contração do Picard | **PASS** (troca de ramo; quantificado) | `p03/*` |
| P0.3 | relaxação / Anderson | não testados, com justificativa | §3.5 |
| P0.4 | preflight e manifesto obrigatórios | **PASS** (87 manifestos; 16 testes; 57/57 preservado) | `manifests/`, `env_final/summary.txt` |
| P1.1 | ordem 2 onde aplicável | **PASS** (trecho suave: 1,8–2,3; com eventos: ≈ 2 nas medidas do intervalo) | `p11/temporal_order.json` |
| P1.1 | conservação, estabilidade, erro por custo | **PASS** | §5.3, §9 |
| P1.1 | admissibilidade | **PASS com redução de ordem**: BDF2 puro **falhou** em N401 (28,70 s) | §5.4 |
| P1.1 | restart BDF2 bit a bit | **NOT_IMPLEMENTED** (o histórico não vai no checkpoint) | §5.2 |
| P1.2 | perfil instrumentado e redução reproduzível de CPU | **PASS**: 2,1–2,3× com resultado idêntico | `p12/*`, `runs/BM_*` |
| P1.2 | meta de 5× local | **não atingida** | §6.3 |
| P1.2 | Jacobiano analítico do selo, *warm-start*, quadratura adaptativa | **NOT_IMPLEMENTED** | §6.3 |
| P1.3 | formulação mecanicista B: domínio, raízes, dissipação, escalas | entregue como protótipo | `p13/countercurrent_mechanistic.*` |
| P1.3 | validação constitutiva independente | **BLOCKED** (dados) | §7.4 |
| P1.3 | fechamento experimental no solver | **NOT_IMPLEMENTED** | §7 |
| P1.3 | junção selada com riser não Chexal | **NOT_VERIFIED** (falha em 56,8 s na exploração) | `runs/BEN_N51_dt0.125` |
| P1.4 | origem da estagnação do protótipo | **PASS** (troca de sinal do erro) | `p14/mhr_error_sign.json` |
| P1.4 | equilíbrio com vazão e ordem 2, protótipo isolado | **PASS** (O(h⁴) no equilíbrio; ordem 1,97–1,99 fora dele) | `p14/muscl_equilibrium_flow.json` |
| P1.4 | MUSCL implícito integrado | **NOT_IMPLEMENTED** | §8.3 |
| P2 | convergência do 1º intervalo | **PASS** (Δp a ≈ 0,1 % em N401) | §9 |
| P2 | robustez da sequência de eventos | **NOT_VERIFIED** (re-selo em N401 com BDF2) | §9.4 |
| P2 | múltiplos ciclos; comparação com Baliño/Wordsworth | **BLOCKED** (recusa 1071; fechamento sem validação) | §9.6 |
| Visualização | séries, mapas de p, α e velocidades, 3D, PNG/GIF/MP4 | **PASS** | `viz/` |
| Regressões | defaults byte-idênticos; opções anteriores preservadas | **PASS** | `env_final/summary.txt` |
| Governança | sem push/merge; `main` = `f3717dd`; PR #5 intocado | **PASS** | `git rev-parse main` |

## 13. Comandos, binários, manifestos e commits

**Binários** (`RES/bin`, sha256):

| Binário | sha256 | Uso |
|---|---|---|
| `prims_f_r13_final` = `prims_f_r13h` | `545a4e736b1dbb548f19f2bf063323574c5e09e3894d0bb52a1113e198d9f7b1` | fonte final; regressões; `T3_*`, `C3_*` |
| `prims_f_check_all` | `23c0dbab24c98235554a455477275003a2e89ac117b50a7f2fe450d0e8bec2e1` | build com verificações |
| `prims_f_r13g` | `e81e9404…` | `C2_*`, `BENCH_N401_DELTA_{MEMO,NEWTON}`, `RS2_*`, `BEN_*` |
| `prims_f_r13f` | `782b4cf2…` | `OT_*`, `BM_*` |
| `prims_f_r13a` … `r13e`, `r13a_prof` | `d51afb07…`, `61c4d663…`, `9456fcfc…`, `a375d151…`, `e9152214…`, `1076f826…` | diagnósticos do Picard, fixtures, perfil |
| `prims_f_r12_campaign` | `00a1045f…` | reprodução do benchmark N401 |

**Manifestos:** 87, todos `PASS`, em `evidence/r13/manifests/manifests_and_decks.tar.gz`, com índice em `index.csv` (id, id único, SHA Git, hashes do binário, do deck e do estado inicial, malha, Δt, tolerância, opções).

**Comandos principais** (`D = validation/diagnostics/ss1_mesh_20261123`):

```bash
# toda corrida nova: preflight + manifesto + corrida vigiada
BIN=$RES/bin/prims_f_r13_final BASE=deck_base.nml RUNS=$RES/r13/runs DECKS=$RES/r13/decks \
  $D/run_preflight.sh ID MAX_WALL_S chave=valor ...
# P0.3: traço e matriz de iteração do Picard
PRIMS_PICARD_TRACE_OUT=trace.csv prims_f picard.nml
PRIMS_PICARD_OPERATOR_OUT=op.csv PRIMS_NEWTON_PROBE_OLD=U.txt PRIMS_NEWTON_PROBE_DT=1e-3 prims_f deck.nml
python3 $D/picard_operator.py op.csv U.txt out.json 0.5 0.125 0.0125 1e-3
# P0.1: verificações de 60 dígitos
python3 $D/delta_pressure_chain_check.py out.json
# P0.2: Newton acoplado
... dissipation_mode='FULLY_IMPLICIT' newton_jacobian='COUPLED' roe_path_quadrature='SPLIT'
# P1.1: BDF2
... time_scheme='BDF2'
# P1.2: cache da geometria do fechamento
... closure_geometry_cache='MEMO'
# P1.3 e P1.4: protótipos
python3 $D/countercurrent_mechanistic.py out.json out.png
python3 $D/muscl_equilibrium_flow.py out.json
# figuras
python3 $D/plot_temporal_pyvista.py OUT --series L=RUN ... --spacetime L=RUN --anim L=RUN
python3 $D/plot_velocity_maps.py OUT L=RUN ...
# regressões
$RES/r13/tools_final_regr13.sh
```

Scripts de campanha preservados em `RES/r13/tools_*.sh` e filas em `RES/r13/queue*.txt`.

**Commits locais** (sem push): ver a entrada da rodada 13 em [CODEX_HANDOFF_STATE.md](CODEX_HANDOFF_STATE.md).

**Próximos passos, em ordem de retorno:**
1. **Fechamento do riser depois da reversão do líquido.** A via com base primária é a lei de bolhas em j (Bendiksen, a do modelo de referência). Ela exige requalificar a junção selada T1/H4/H7 para um riser *drift-flux*; hoje a junção falha com ele em 56,8 s. Sem isso não há ciclo-limite.
2. Dados de fração de vazio em D ≈ 50 mm, 10–30° da vertical, j_l ≤ 0 com j > 0, para validar qualquer escolha.
3. Robustez dos eventos de limiar (re-selo de N401): N801 ou Δt menor.
4. Jacobiano analítico do selo: é onde está o custo que resta (6900 estados por solução da face).
5. MUSCL implícito: perfil de equilíbrio local para o sistema completo e limitador diferenciável.

## 14. Referências

- Baliño, J. L.; Burr, K. P.; Nemoto, R. H. (2010). *Modeling and simulation of severe slugging in air–water pipeline–riser systems*. Int. J. Multiphase Flow 36, 643–660. Medições do SS1 (T_exp = 85,6 s; Δp_exp = 0,51 bar na base do riser) e fechamento do riser (eqs. 32–36).
- Bendiksen, K. H. (1984). *An experimental investigation of the motion of long bubbles in inclined tubes*. Int. J. Multiphase Flow 10(4), 467–483 ([registro](https://scilit.net/publications/61f03dc3a990b8e8babc5ee6a563f1c1)).
- Barnea, D.; Ben Yoseph, N.; Taitel, Y. (1986). *Flooding in inclined pipes — effect of entrance section*. Can. J. Chem. Eng. 64(2), 177–184 ([TAU](https://cris.tau.ac.il/en/publications/flooding-in-inclined-pipes-effect-of-entrance-section/)).
- Taitel, Y.; Barnea, D.; Dukler, A. E. (1982). *A film model for the prediction of flooding and flow reversal for gas–liquid flow in vertical tubes*. Int. J. Multiphase Flow 8(1), 1–10 ([registro](https://scilit.com/publications/d5dd9992520f630d9eb27093ac7b27ab)).
- Barmak, I.; Gelfgat, A.; Ullmann, A.; Brauner, N. (2016). *Stability of stratified two-phase flows in inclined channels*. Phys. Fluids ([texto](https://www.eng.tau.ac.il/~gelfgat/documents/Gelfgat_Ref67.pdf)): duas soluções de *holdup* em contracorrente.
- Deendarlianto et al. ([2005](https://pse.ugm.ac.id/wp-content/uploads/sites/36/Deendarlianto_2005.pdf), [2006](https://pse.ugm.ac.id/wp-content/uploads/sites/36/Deendarlianto_2006.pdf), [2010](https://pse.ugm.ac.id/wp-content/uploads/sites/36/Deendarlianto_2010.pdf)): filme e *flooding* em tubo inclinado de 16 mm; tese UGM, CCFL em 50 mm ([UGM](https://etd.repository.ugm.ac.id/home/detail_pencarian_downloadfiles/1806025)); *flooding* em 51 mm ([OSTI 5116550](https://www.osti.gov/biblio/5116550)).
- Ghiaasiaan, S. M.; Taylor, K. E.; Kamboj, B. K.; Abdel-Khalik, S. I. (1995). Nucl. Sci. Eng. 119, 182–194 ([OSTI 46152](https://www.osti.gov/biblio/46152-countercurrent-two-phase-flow-regimes-void-fraction-vertical-inclined-channels)); Lillibridge et al. (1994) ([OSTI 5314859](https://www.osti.gov/biblio/5314859)).
- Chexal, B. et al. (1992). *Void Fraction Technology for Design and Analysis*. EPRI.
- Hairer, E.; Nørsett, S. P.; Wanner, G. *Solving ODEs I* (BDF de passo variável; zero-estabilidade do BDF2 para r < 1 + √2).
- Knuth, D. E. *TAOCP* v. 2 (two-sum); Dekker, T. J. (1971). Numer. Math. 18, 224–242.
