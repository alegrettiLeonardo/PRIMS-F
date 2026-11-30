# PRIMS-F — Rodada 14: Bendiksen, junção genérica T1/H4/H7 e ciclos SS1

Rodada de 24/11/2026 — máquina `BRJGSD461043` (WSL `weg-linux`, gfortran 13.3.0, 4 núcleos).

- **Branch:** `implementation/ss1-mesh-muscl-countercurrent-20261123`; HEAD inicial `027a4fd` (rodada 13: `358c2de`, `0258fce`, `027a4fd`), confirmado.
- **Sem push, MR ou merge;** `main` (`f3717dd`) e PR #5 intocados.
- **Evidência bruta:** `RES/r14` (`RES = ~/Documentos/PRIMS-F-ss1-mesh-results-20261123`); cópias leves em [evidence/r14/](../validation/diagnostics/ss1_mesh_20261123/evidence/r14/).
- **`AGENTS.md`:** procurado de novo na worktree e na raiz do repositório; não existe. Nenhuma instrução foi criada. As regras seguidas são as do prompt da rodada e do [CODEX_HANDOFF_STATE.md](CODEX_HANDOFF_STATE.md).

**Não mudou:** EOS, propriedades, geometria, contornos, equações dos fechamentos (Chexal e Bendiksen), a matemática da junção T1/H4/H7, as recusas, `tol_res = 1e-10` e o comportamento padrão (byte-idêntico, §12). Nenhuma opção numérica nova foi criada.

**Código novo (somente escrita; nenhum resultado muda, §12):**

| Diagnóstico | Como liga | O que grava |
|---|---|---|
| `PRIMS_SEAL_WAVE_OUT` | variável de ambiente | a cada recusa 1621 da face selada: local do teste (limite comum, H4, H7), velocidade da frente, autovalores dos estados estrela e os dois estados da face |
| `PRIMS_SEAL_LAX_OUT` | variável de ambiente | a cada passo aceito: configuração, velocidade da frente, margem de Lax λ₂(U_L1) − s, α e u_g de U_L1 |
| `bdf2_steps.csv` | automático com `time_scheme='BDF2'` | método de cada passo aceito (BDF2 ou Euler), o motivo do Euler e a configuração da junção |

**Ferramentas novas:** `binary_audit.py`, `bendiksen_limits.py`, `plot_lax_margin.py`, `reseal_analysis.py`.

## Resumo

| Item | Status | Resultado em uma linha |
|---|---|---|
| P0.1 Auditoria dos binários | **PASS** | O binário final `545a4e73…` é reconstruído bit a bit do commit `358c2de`. Dos 87 manifestos: 26 `VALID`, 41 `EQUIVALENT`, 14 `REPRODUCED` (todos bit a bit com o binário final; 3 deles são corridas que travam sem aceitar passo), 6 `INVALID` (BDF2 puro, já superado na rodada 13), 0 `NOT_VERIFIED`. Nenhuma conclusão da rodada 13 muda. |
| P0.2 Bendiksen × referências | **PASS** contra a transcrição do projeto; **NOT_VERIFIED** contra os PDFs | A implementação coincide com BBN2010 eqs. 32–36 como transcritas no projeto. Os PDFs de BBN2010 e Bendiksen (1984) não estão nesta máquina (download: HTTP 502). O documento Burr só fixa a forma genérica do *drift-flux*. |
| P0.3 Limites assintóticos | **PASS** (40 dígitos) | α → 0⁺ é regular: u_g e λ₂ → C_d j + U_d. α → 1⁻ **não existe** no fechamento: ele é singular em α_c ≈ 0,84. Em Fr = 3,5 o fechamento salta (u_g −2,9 %) e uma faixa de estados conservativos não tem ramo consistente. |
| P0.4 Junção genérica | **PASS** (interface); qualificação com Bendiksen **parcial** | A junção já acessa o fechamento só por rotinas genéricas; o único vínculo explícito com o Chexal é a guarda de qualificação. Nenhuma linha da matemática da junção mudou. Duas regiões sem configuração implementada foram identificadas (§4.4). |
| P0.5 Falha em 56,8 s | diagnóstico **PASS**; correção **BLOCKED** | A frente H7 perde a condição de Lax: λ₂(U_L1) − s cai de 1,63 m/s a 5e-9 m/s em 5,3 s enquanto o fim do oleoduto alaga (α 0,56 → 0,075). Falta uma configuração de onda; não é hipótese do Chexal, nem limite do Bendiksen, nem Jacobiano. A mesma falha se repete com Δt/2. Com BDF2 a corrida para 0,8 s antes por outra causa, também isolada: massa de gás evanescente (1e-21) na 1ª célula do riser e a regra de positividade da busca linear. |
| P1.1 Reversão do líquido | **PASS** (mapa algébrico); validação **BLOCKED** | Reta de reversão, hiperbolicidade e Wallis calculados. O solver nunca chegou a u_l < 0 com Bendiksen (mínimo +0,24 m/s). Não há dado experimental de contracorrente aqui. |
| P1.2 Re-selo curto | **PASS** (mecanismo); duração **não convergida** | Depois da 1ª penetração o gás passa como um filete (10⁻² kg/m²s contra 528 de líquido) enquanto a coluna ainda cresce. Com menos difusão numérica o filete cruza zero. O re-selo aparece em N201 e N401 e persiste até Δt/4. A duração converge em Δt (N401: 0,88 → 2,63 → 2,85 s) mas não em malha (N201: 0,9 s; N401: 2,9 s). |
| P1.3 BDF2 híbrido | **PASS** com ressalva | Os passos de Euler se concentram na fase selada: em N401 com Δt = 0,125 s, 77 dos 82 (com Δt = 0,03125 s sobram 32 em 2298). 1º intervalo extrapolado em Δt e malha: T ≈ 37,85 s, Δp ≈ 43,05 kPa. Conservação a 1e-12 kg. O reinício do BDF2 não é bit a bit (o checkpoint não guarda U^(n−1)): 45 Pa no 1º passo, 0,34 Pa 3 s depois. |
| P1.4 MUSCL no solver | **NOT_IMPLEMENTED** | Nada além do protótipo da rodada 13. |
| P2 Ciclos com Bendiksen | **BLOCKED** | A corrida para em 56,8 s, antes do primeiro ciclo. Sem período, sem Δp, sem comparação com Baliño. |
| Regressões | **PASS** | Default byte-idêntico; 11 opções das rodadas 10–13 bit a bit iguais às corridas da rodada 13; 31/31 Fortran, 123 Python, 8/8 CLI, decks e 16/16 preflight; cache `MEMO` = `OFF` bit a bit com riser Bendiksen. |

## 1. P0.1 — Auditoria dos binários da rodada 13

### 1.1 O binário final corresponde ao commit

- Reconstrução limpa do commit `358c2de` (`make clean && make`): sha256 `545a4e736b1dbb548f19f2bf063323574c5e09e3894d0bb52a1113e198d9f7b1`, **idêntico** ao binário final da rodada 13 (`RES/bin/prims_f_r13_final` = `prims_f_r13h` = `prims_f_c358c2de`).
- A rodada 13 usou oito binários de desenvolvimento antes do final. Cada manifesto grava o sha256 do binário usado; a auditoria agrupa os 87 manifestos por esse hash.

### 1.2 Critério de classificação (`binary_audit.py`)

| Classe | Critério |
|---|---|
| `VALID` | corrida feita com o binário final, ou binário usado de propósito para outra finalidade (perfil `-pg`; binário da rodada 12 na reprodução do benchmark) |
| `REPRODUCED` | corrida refeita nesta rodada com o binário final: arquivos de saída **bit a bit iguais** (`monitor.csv`, `checkpoint.dat`, `junction_transmission.csv`, `conservation.csv`, `fields.csv`) ou, para uma corrida que trava, o mesmo travamento (nenhum passo aceito; parada pela guarda de custo) |
| `EQUIVALENT` | binário intermediário cujas mudanças posteriores não agem na corrida (código atrás de uma opção que a corrida não usa); **não foi refeita**; o argumento é sustentado pelas corridas refeitas do mesmo estágio |
| `INVALID` | superada: uma mudança posterior age nela e muda o resultado |
| `NOT_VERIFIED` | nenhuma das anteriores |

`EQUIVALENT` é um argumento de caminho de código, não uma repetição. Nas três corridas que travam, os arquivos comparados só contêm o estado inicial: o que se reproduz ali é o travamento, e isso está marcado na tabela do §1.4.

### 1.3 Resultado por binário

| Binário | Estágio | O que o estágio acrescentou | Manifestos | Classificação |
|---|---|---|---|---|
| `00a1045f` | rodada 12 final | — | 1 | 1 `VALID` (reprodução do benchmark com o binário antigo, de propósito) |
| `d51afb07` | r13a | traço do Picard (só escrita) | 3 | 1 `REPRODUCED`, 2 `EQUIVALENT` |
| `1076f826` | r13a `-pg` | compilação de perfil | 2 | 2 `VALID` (só o perfil de chamadas foi usado) |
| `61c4d663` | r13b | sonda de regime no traço (só escrita) | 1 | 1 `REPRODUCED` |
| `9456fcfc` | r13c | `PRIMS_PICARD_OPERATOR_OUT` (só escrita) | 2 | 2 `EQUIVALENT` |
| `a375d151` | r13d | passo da diferença no despejo do operador | 0 | ver lacuna abaixo |
| `e9152214` | r13e | `SPLIT`, `COUPLED`, BDF2, checkpoint `DELTA` | 6 | 2 `REPRODUCED`, 4 `EQUIVALENT` |
| `782b4cf2` | r13f | `closure_geometry_cache` | 30 | 7 `REPRODUCED`, 23 `EQUIVALENT` |
| `e81e9404` | r13g | `junction_seal_unqualified_riser` | 19 | 3 `REPRODUCED`, 10 `EQUIVALENT`, 6 `INVALID` |
| `545a4e73` | r13h = final | redução de ordem do BDF2 | 23 | 23 `VALID` |
| **Total** | | | **87** | **26 `VALID`, 41 `EQUIVALENT`, 14 `REPRODUCED`, 6 `INVALID`, 0 `NOT_VERIFIED`** |

- **Os 6 `INVALID`** são as corridas `T2_*` (BDF2 antes da redução de ordem). A rodada 13 já as tinha substituído pelas `T3_*`, feitas com o binário final; nenhum número do relatório da rodada 13 vem delas.
- **Lacuna de proveniência registrada:** os despejos `OP_STALL_h1e-7` e `OP_STALL_h1e-5` (matriz de iteração do Picard com outros passos de diferença, §3.2 da rodada 13) foram produzidos com o binário r13d reaproveitando o manifesto de `OP_STALL` (r13c), sem preflight próprio. Eles só serviram para mostrar que o resultado não depende do passo da diferença; a conclusão do §3 da rodada 13 (troca de ramo, não perda de contração) não depende deles. Ficam **NOT_VERIFIED** quanto à proveniência.

### 1.4 Casos decisivos refeitos com o binário final

| Corrida da rodada 13 | Binário original | O que é | Comparação com o binário final |
|---|---|---|---|
| `BENCH_N401_DELTA_MEMO` | `e81e9404` (r13g) | N401 `DELTA` + `MEMO` até a recusa | **bit a bit igual** (5 arquivos) |
| `BEN_N51_dt0.125` | `e81e9404` (r13g) | Bendiksen até 56,82 s | **bit a bit igual** (5 arquivos) |
| `BM_N51_T36_MEMO` | `782b4cf2` (r13f) | benchmark da junção, `MEMO` | **bit a bit igual** (5 arquivos) |
| `BM_N51_T36_OFF` | `782b4cf2` (r13f) | benchmark da junção, cache desligado | **bit a bit igual** (5 arquivos) |
| `C2_CPL_N51` | `e81e9404` (r13g) | campanha N51 `COUPLED` + `SPLIT` até a recusa | **bit a bit igual** (5 arquivos) |
| `FI_STALL` | `d51afb07` (r13a) | `FULLY_IMPLICIT` sem `SPLIT` (trava) | **bit a bit igual** (5 arquivos); as duas travam sem aceitar passo (guarda de custo), os arquivos só têm o estado inicial |
| `FX_FI_COUPLED_GAUSS` | `e9152214` (r13e) | idem com `GAUSS` (trava) | **bit a bit igual** (5 arquivos); as duas travam sem aceitar passo (guarda de custo), os arquivos só têm o estado inicial |
| `FX_FI_COUPLED_SPLIT` | `e9152214` (r13e) | estado congelado de 53,05 s, `COUPLED` + `SPLIT` | **bit a bit igual** (5 arquivos) |
| `OT_BDF2_CPL_dt0.0625` | `782b4cf2` (r13f) | ordem temporal | **bit a bit igual** (5 arquivos) |
| `OT_BDF2_CPL_dt0.125` | `782b4cf2` (r13f) | ordem temporal, 0–10 s | **bit a bit igual** (5 arquivos) |
| `OT_BDF2_EXT_dt0.0625` | `782b4cf2` (r13f) | ordem temporal | **bit a bit igual** (5 arquivos) |
| `OT_BDF2_EXT_dt0.125` | `782b4cf2` (r13f) | ordem temporal (repetição já feita na rodada 13 com o binário final) | **bit a bit igual** (5 arquivos) |
| `OT_BE_LAG_dt0.125` | `782b4cf2` (r13f) | ordem temporal, Euler | **bit a bit igual** (5 arquivos) |
| `PIC_STALL2` | `61c4d663` (r13b) | Picard no estado de 53,05 s (trava) | **bit a bit igual** (5 arquivos); as duas travam sem aceitar passo (guarda de custo), os arquivos só têm o estado inicial |

- **`COUPLED` + `SPLIT`:** o estado congelado de 53,05 s e a campanha N51 inteira (545 passos até a recusa em 64,49 s) saem bit a bit iguais.
- **Ordem temporal do BDF2:** as cinco corridas de 0–10 s refeitas saem bit a bit iguais; a tabela de ordem do §5.3 da rodada 13 fica como está.
- **N401:** o benchmark `BENCH_N401_DELTA_MEMO` sai bit a bit igual (592 passos, 65,39 s). A corrida BDF2 de N401 com o re-selo curto já era do binário final; refeita com o binário desta rodada (`T4_BDF2_N401_dt0.125`), os cinco arquivos de saída saem bit a bit iguais aos da `T3_BDF2EXT_N401_dt0.125`: os diagnósticos desta rodada não mudam o resultado.
- **Benchmark da junção:** `BM_N51_T36_OFF` e `BM_N51_T36_MEMO` bit a bit iguais. Os tempos desta repetição (309 s e 144 s, razão 2,15) foram medidos com outras corridas na máquina e **não** substituem os da rodada 13 (2,14×).
- **Bendiksen, 56,8 s:** bit a bit igual (485 passos, parada em 56,824953 s).

**Gate P0.1: PASS.** Nenhuma conclusão da rodada 13 muda.

## 2. P0.2 — Bendiksen (`closure_riser = 2`) contra as referências

### 2.1 Fontes disponíveis e não disponíveis

| Fonte | Situação nesta rodada |
|---|---|
| Documento Burr (`sistema_oleoduto_riser.pdf`) | lido. Dá a forma genérica Φ = j_g − α[C_d j + U_d] e diz que o riser é sempre não estratificado; **não** contém os coeficientes de Bendiksen |
| Baliño, Burr & Nemoto (2010), eqs. 32–36, p. 647 | PDF **não** está nesta máquina; o download falhou (HTTP 502). Usada a transcrição conferida em rodadas anteriores: [BENCHMARK_REFERENCE.md](BENCHMARK_REFERENCE.md) §5.2 e [IMPLEMENTATION_PHYSICS.md](IMPLEMENTATION_PHYSICS.md) §4.2 |
| Bendiksen (1984) | PDF **não** disponível. O que se diz dele abaixo é de memória e está marcado como tal |

### 2.2 Equação — referência — implementação

| Item | Referência (BBN2010, pela transcrição do projeto) | Implementação (`scr/module_closure_law.f90`, `drift_coefficients_si`) | Diferença |
|---|---|---|---|
| Forma do fechamento | j_g = α(C₀ j + U_d), com j = j_l + j_g; Burr: Φ = j_g − α[C_d j + U_d] | resíduo Φ = α[−u_g + C₀((1 − α)u_l + α u_g) + U_d] | nenhuma (mesma raiz; sinal global trocado) |
| Froude | Fr_j = \|j\|/√(gD) | `fr=abs(j)/vref`, `vref=sqrt(G*D)` | nenhuma |
| Ramo Fr_j < 3,5 | C₀ = 1,05 + 0,15 sen θ; U_d = √(gD)(0,35 sen θ + 0,54 cos θ) | `Cd=1.05+0.15*sin(theta)`; `Ud=vref*(0.35*sin(theta)+0.54*cos(theta))` | nenhuma |
| Ramo Fr_j > 3,5 | C₀ = 1,2; U_d = 0,35 √(gD) sen θ | idem | nenhuma |
| Fr_j = 3,5 | não definido na fonte | atribuído ao ramo superior | decisão numérica declarada |
| Inclinação | não transcrita | recusa fora de [−30°, 90°] (`CLOSURE_DOMAIN`) | domínio computacional do projeto |
| Sinal das velocidades | não transcrito | velocidades com sinal; nada é truncado para cocorrente | o código diz no comentário que a validação de contracorrente é uma qualificação à parte |
| α | — | exige 0 < α < 1; em α = 0 a junção usa o fluxo de líquido puro sem chamar o fechamento | — |
| g = 0 | — | C₀ = 1,2; U_d = 0 | extensão do projeto, sem validação |

### 2.3 Discrepâncias e domínio

- **sen θ × sen² θ.** A variante `MONTGOMERY = 4` do projeto usa C₀ = 1,05 + 0,15 sen² θ e Froude em j_l (dissertação, p. 151). De memória, a forma com sen² θ e Froude na velocidade do líquido é a do artigo original de Bendiksen (1984); a forma com sen θ e Froude em j é a que o projeto transcreveu de BBN2010. **Não foi possível conferir nenhuma das duas nos PDFs nesta rodada.** As duas coincidem em θ = 0° e 90°. A diferença máxima é 0,0375 em C₀ (θ = 30°); nos ângulos do riser em catenária amostrados aqui (2,33° na base e 72,75° no trecho superior) ela é 0,6 % e 0,5 % de C₀.
- **Origem física.** A correlação descreve a velocidade de translação de bolhas alongadas (escoamento pistonado) num líquido em movimento. Usá-la como lei de deslizamento média para qualquer α é uma decisão do modelo de BBN2010, não uma propriedade demonstrada pela correlação.
- **Domínio em α.** O fechamento é singular em α_c ≈ 0,84 (§3.2). Não representa gás quase puro.
- **Domínio em Fr.** Em Fr = 3,5 a lei é descontínua (§3.3).
- **Reversão do líquido.** Algebricamente o fechamento define u_l para qualquer j e qualquer α < α_c, inclusive u_l < 0 (§6). Os textos disponíveis não impõem restrição de sinal. Se BBN2010 trata ou restringe a reversão: **NOT_VERIFIED** (PDF indisponível).

**Gate P0.2: PASS** para a coerência implementação × transcrição do projeto; **NOT_VERIFIED** para a conferência direta nas páginas de BBN2010 e de Bendiksen (1984).

## 3. P0.3 — Limites assintóticos do fluxo conservativo com Bendiksen

Ferramenta: `bendiksen_limits.py` (mpmath, 40 dígitos; EOS e escalas do deck SS1). Resultados em `p03/bendiksen_limits.json` e `p03/bendiksen_kinematic_field.json`.

### 3.1 Recuperação das velocidades

Dentro de um ramo C_d e U_d são constantes. Com U₁ = (1 − α)ρ_l, U₂ = αρ_g e U₃ = U₁u_l + U₂u_g, a recuperação é um sistema linear 2 × 2:

- u_g(1 − αC_d) − C_d(1 − α)u_l = U_d
- U₁u_l + U₂u_g = U₃

Daí u_g = [C_d(1 − α)u_l + U_d]/(1 − αC_d) e u_l = [(1 − αC_d)j − αU_d]/(1 − α).

### 3.2 α → 0⁺ e α → 1⁻

**α → 0⁺ (riser quase só líquido): regular.** Estado de teste: θ = 72,75°, p = 222,8 kPa, u_l = 0,4 m/s.

| α | G_g/U₂ = u_g (m/s) | C_d j₀ + U_d (m/s) | diferença relativa | λ₂ − limite (m/s) |
|---|---|---|---|---|
| 1e-2 | 0,837456 | 0,832255 | 6,2e-3 | 5,2e-3 |
| 1e-4 | 0,832288 | 0,832236 | 6,2e-5 | 5,1e-5 |
| 1e-8 | 0,8322361109 | 0,8322361058 | 6,2e-9 | 5,1e-9 |
| 1e-12 | 0,8322361058 | 0,8322361058 | 6,2e-13 | 5,1e-13 |
| 1e-16 | idem | idem | 6,2e-17 | 3,1e-17 |

- u_g e λ₂ tendem a C_d j₀ + U_d com erro 0,62·α e 0,52·α; os três autovalores são reais em todos os pontos.
- **λ₂ ≈ u_g em todo o domínio.** Com C_d e U_d constantes, ∂(αu_g)/∂α a j constante é C_d j + U_d = u_g: no limite incompressível o campo cinemático é linearmente degenerado. Nos 20 estados da varredura, \|λ₂ − u_g\| ≤ 6,5e-4 m/s. Com o Chexal, C₀ e V_gj dependem de α e o campo é genuinamente não linear; essa é a diferença estrutural entre os dois fechamentos para a junção.
- **Campo da curva cinemática da junção (curva z, α = z²): regular em α → 0.**

| θ | u_l (m/s) | α | λ₂ (m/s) | dp/dα na curva (Pa) | dU₃/dα na curva |
|---|---|---|---|---|---|
| 2,33° | 0,4334 | 1e-2 | 0,859791 | −181,29 | −855,18 |
| 2,33° | 0,4334 | 1e-6 | 0,855288 | −177,48 | −850,70 |
| 2,33° | 0,4334 | 1e-12 | 0,855288 | −177,48 | −850,70 |
| 72,75° | 0,4 | 1e-2 | 0,837456 | −190,81 | −833,45 |
| 72,75° | 0,4 | 1e-6 | 0,832237 | −186,29 | −828,25 |
| 72,75° | 0,4 | 1e-12 | 0,832236 | −186,29 | −828,25 |
| 72,75° | −0,5 | 1e-4 | **−0,241661** | −66,55 | +240,50 |

A última linha mostra a região do §4.4: com líquido descendo a 0,5 m/s a onda cinemática do riser anda para baixo.

**α → 1⁻: o limite não existe.** O determinante da recuperação é (1 − α)[ρ_l(1 − αC_d) + ρ_g αC_d], que se anula em

- α_c = 1/[C_d(1 − ρ_g/ρ_l)] = **0,8396** (ramo Fr < 3,5) e **0,8349** (ramo Fr ≥ 3,5), contra 1/C_d = 0,8380.

Com U₃ fixo, u_g ∝ 1/(α_c − α):

| α_c − α | u_g (m/s) | u_l (m/s) |
|---|---|---|
| 1e-1 | 5,99 | 1,12 |
| 1e-2 | 59,9 | 1,21 |
| 1e-3 | 599 | −4,05 |
| 1e-4 | 5995 | −57,7 |

- O fechamento não tem limite de gás puro: em α = 1, j_g = C_d j + U_d ≠ j. O domínio é α < α_c.
- **Consequência para o P2:** na expulsão do gás de um ciclo SS1 a fração de vazio do riser pode passar de 0,84. Ali o fechamento Bendiksen deixa de ter solução. A corrida desta rodada não chegou lá (α máximo 0,28).

### 3.3 Autoestrutura e troca de ramo

- **Hiperbolicidade:** 20 de 20 estados da varredura (α de 1e-3 a 0,8; u_l de −0,3 a +0,4 m/s; os dois ramos) têm três autovalores reais; λ₂ de −0,003 a 20,4 m/s; acústicos ±33 a ±452 em unidades adimensionais.
- **Troca de ramo em Fr = 3,5** (j = 2,513 m/s com √(gD) = 0,718 m/s):

| Grandeza | Ramo Fr < 3,5 | Ramo Fr ≥ 3,5 | Salto |
|---|---|---|---|
| u_g em j = 2,513 m/s (θ = 72,75°) | 3,3533 m/s | 3,2553 m/s | −0,098 m/s (−2,9 %) |

Em variáveis conservativas o salto abre uma faixa de U₃ **sem ramo consistente**: o ramo inferior devolve Fr ≥ 3,5 e o superior devolve Fr < 3,5.

| α | Largura relativa da faixa de U₃ sem ramo |
|---|---|
| 0,10 | 0,45 % |
| 0,30 | 1,9 % |
| 0,45 | 4,2 % |
| 0,60 | 10,4 % |

- É um salto do fechamento, não uma quina. A quadratura `SPLIT` da rodada 13 trata as quinas do estratificado; ela **não** trata esse salto, e nenhum método contínuo trataria. Um estado que cruze Fr = 3,5 no riser é uma recusa legítima.
- Na corrida SS1 desta rodada o Froude máximo do riser foi 1,29: a troca não foi exercitada.

### 3.4 Estados do solver, `DELTA` e `PRESSURE`

- Os 5508 estados de células do riser gravados pela corrida Bendiksen satisfazem o fechamento a **6,7e-16 m/s** (u_g gravado contra C_d j + U_d recalculado).
- `u1_storage='DELTA'` é armazenamento compensado de U₁ e não depende do fechamento. `junction_seal_ijac_u2='PRESSURE'` é uma regra da cadeia sobre rotinas genéricas (§4.1).
- **Com `DELTA`** (corrida `LAX_BEN_N51`, coluna U₂ do Jacobiano da junção no modo padrão): 485 passos aceitos e 25 rejeitados, 1572 iterações de Newton, resíduo aceito máximo 9,8e-11, balanço de massa 6,4e-13 kg (líquido) e 1,7e-16 kg (gás).
- **Com `DELTA` e `PRESSURE`** (`B14_BEN_PRESSURE_N51`): mesmos 485 passos aceitos e 25 rejeitados, 1570 iterações, mesma parada em 56,824953 s com 3621 na face 53; a pressão na base difere no máximo 9,6e-8 Pa da corrida anterior; resíduo aceito máximo 9,7e-11.

**Gate P0.3: PASS.**

## 4. P0.4 — Junção T1/H4/H7 com fechamento genérico

### 4.1 Auditoria das dependências do Chexal

| Componente (`module_simulate_pipe_riser.f90`) | Como acessa o fechamento | Dependência do Chexal |
|---|---|---|
| Estados, fluxos e autoestrutura (`t1_flux`, `t1_eig`) | pelo identificador do fechamento de cada lado (`id_left`, `id_right`) | nenhuma |
| Curvas acústicas (`t1s_curvep`: família 1 no oleoduto, família 3 no riser) | idem | nenhuma |
| Curva cinemática do riser (`t1s_curvez`, `t1s_fieldz`; α = z², EOS reconstruída exatamente) | r₂ e ∇α·r₂ vindos de `t1_eig` | nenhuma; limite α → 0 conferido para Bendiksen (§3.2) |
| Fluxo do riser só líquido (`t1s_rflux`) | fórmula F = (U₃, 0, U₃²/U₁ + p), sem chamar o fechamento | nenhuma |
| Mapa do selo e Jacobiano implícito (`t1s_res`, `t1s_solve2`, `t1s_ijac`) | compõem as rotinas acima | nenhuma |
| Indicadores de regime (`t1s_regime`) | só o fechamento estratificado (lado do oleoduto) | nenhuma |
| Guarda de qualificação (`main.f90`) | recusa a junção selada fora do par estratificado + `CHEXAL_1992`, salvo `junction_seal_unqualified_riser` | **única dependência explícita**; mantida |
| Comentários do código | afirmam λ₂ → V_gj(0) em α → 0 | frase herdada do Chexal; para Bendiksen o limite é C_d j + U_d |

A interface constitutiva compartilhada pedida no item já existe: é o par `t1_flux`/`t1_eig`. Nenhuma linha da matemática da junção foi alterada nesta rodada; os resultados com Chexal são bit a bit os mesmos (§12).

### 4.2 Contagem de ondas

| Configuração | Condições testadas no código | Significado |
|---|---|---|
| Limite comum (g₀ = 0) | λ₁(U_L*) < 0; λ₂(U_R*) > 0; λ₃(U_R*) > 0 | — |
| H4 (gás passa) | λ₁(U_L*) < 0; λ₂(U_L*) > 0; λ₂(U_R*) > 0; λ₃ > 0 | onda acústica para o oleoduto; duas ondas para o riser; face subsônica |
| H7 (selo; frente de líquido) | s ≤ 0 (senão 1626); λ₁(U_L1) < 0; **λ₂(U_L1) > s**; λ₂(U_M) > 0; λ₃ > 0 | a frente é um choque de Lax da família cinemática do oleoduto |

- As contagens não usam nenhuma propriedade do Chexal; usam os autovalores do fechamento de cada lado.
- Elas **supõem** λ₂ > 0 no riser (o gás sobe). Com Chexal isso vale no domínio em que ele é aceito. Com Bendiksen λ₂ = C_d j + U_d, que é negativo para j < −U_d/C_d: −0,376 m/s na base (θ = 2,33°) e −0,297 m/s no trecho a 72,75°.

### 4.3 g₀, Rankine–Hugoniot da frente e continuidade H4/H7

- **g₀** é o valor em z → 0 de g(z) = G_g(U_L*) − G_g(U_R*(z)): o gás que a face ainda transmitiria no limite de riser só líquido. g₀ > 0 seleciona H4; g₀ < 0 seleciona H7. A definição só usa fluxos.
- **Frente móvel, s[U] = [F].** Do lado do riser não há gás (U₂ = 0, G_g = 0); a equação do gás dá s = G_g(U_L1)/U₂(U_L1) = u_g(U_L1). O mapa do selo zera as outras duas: s[U₁] − [G_l] e s[U₃] − [F₃] (`t1s_res`). As três condições valem para qualquer fechamento.
- **Continuidade H4 → H7** (Δt = 0,125 s; `junction_transmission.csv`):

| Grandeza na face | Bendiksen (SEAL em 51,56 s) | Chexal (SEAL em 28,81 s) |
|---|---|---|
| G_g* nos passos antes do selo → no selo (kg/m²s) | 5,1e-2; 2,9e-2; 7,3e-3 → 0 | 1,1e-3; 1,8e-4 → 0 |
| variação de F₃* por passo: antes; no selo; depois (Pa) | 77,6; 78,8; 84,1 | 61,7; 61,7; — |
| variação de G_l* no passo do selo (kg/m²s) | −6,1 | −0,29 |
| variação de G_l* nos três passos seguintes | −9,0; −8,9; −8,7 | — |

  O gás se extingue de forma contínua e F₃* não salta. Com Bendiksen G_l* cai 1,1 % no passo do selo, menos do que nos passos seguintes: é a dinâmica depois do selo (o riser passa a aceitar menos líquido, §5.3), não um salto da troca de configuração.

### 4.4 Regiões sem configuração implementada

| Região | Condição | O que falta | Onde aparece |
|---|---|---|---|
| A — alagamento do fim do oleoduto | λ₂(U_L1) → s na frente H7 | rarefação cinemática do lado do oleoduto presa à frente (configuração transônica) | corrida Bendiksen, 56,82 s (§5) |
| B — descida no riser | λ₂ do riser ≤ 0, isto é, j ≤ −U_d/C_d | configuração com a onda cinemática do riser entrando na junção | não alcançada; prevista pelo §3.2 |

Nas duas o solver recusa com 1621 (configuração de ondas violada). São recusas legítimas e foram mantidas.

**Gate P0.4: PASS** para a auditoria e a interface. A qualificação da junção com Bendiksen fica **parcial**: H4 e H7 funcionam nos 485 passos exercitados, com `tol_res` cumprida; as regiões A e B não têm configuração. A guarda de qualificação continua recusando o par por padrão.

## 5. P0.5 — A falha da corrida Bendiksen em 56,8 s

### 5.1 Reprodução rastreável

| Corrida | Binário | Resultado |
|---|---|---|
| `BEN_N51_dt0.125` (rodada 13) | `e81e9404` (r13g) | para em 56,824953 s; status 3621 |
| `A14_BEN_N51` | `545a4e73` (final da rodada 13) | bit a bit igual |
| `LAX_BEN_N51` | `ea3fddf7` (esta rodada, com o registro da margem) | mesmos 485 passos e mesmo instante |
| `FX_BEN_FAIL` — **fixture mínimo** | `2c0cf695` (r14a) | parte do último estado aceito (`p05/U_ben_fail_old.txt`), Δt inicial 1e-4 s: 13 tentativas recusadas, 77 iterações, 8 s de CPU; 1038 recusas 1621 registradas |

### 5.2 O que falha

O status 3621 é uma recusa da **face da junção** (FACE + 1621), não do fechamento do riser. O registro `PRIMS_SEAL_WAVE_OUT` mostra que as 1038 recusas do fixture ocorrem todas no teste de ondas da configuração **H7**, e sempre na mesma desigualdade:

| Grandeza (última tentativa; unidades adimensionais, ω_u = 0,53 m/s) | Valor |
|---|---|
| velocidade da frente s | −9,1940 (−4,87 m/s) |
| autovalores de U_L1 (oleoduto, atrás da onda 1) | −133,31; **−9,1945**; +141,47 |
| autovalores de U_M (riser) | −2825,58; +1,6139; +2827,21 |
| α de U_L1 | 0,0746 |
| u_g de U_L1 | −9,1940 |

O teste λ₂(U_L1) > s falha por 5e-4 e a margem vai a zero pelas tentativas seguintes. Todos os outros testes passam.

### 5.3 A margem de Lax ao longo da corrida

![Margem de Lax da frente H7](../validation/diagnostics/ss1_mesh_20261123/evidence/r14/viz/lax_margin.png)

`PRIMS_SEAL_LAX_OUT`, um ponto por passo aceito (`plot_lax_margin.py`, `p05/lax_margin.json`):

| Corrida N51 | Fase H7 | Margem λ₂(U_L1) − s | α de U_L1 | u_g de U_L1 = s |
|---|---|---|---|---|
| Chexal | 28,81 → 35,31 s (53 passos) | 1,612 → 1,615 m/s (constante) | 0,560 → 0,557 | ≈ 0 (−0,002 m/s) |
| Bendiksen | 51,56 → 56,82 s (52 passos) | 1,625 → máx. 3,44 → **5,4e-9 m/s** | 0,559 → **0,0746** | 0 → **−4,87 m/s** |

- Com Chexal o fim do oleoduto fica como estava e a frente não se move.
- Com Bendiksen o riser aceita menos líquido do que o oleoduto entrega (G_l* cai de 528 para 395–430 kg/m²s logo depois do selo). O líquido se acumula na última célula do oleoduto, a frente recua para dentro do oleoduto cada vez mais depressa e o gás é empurrado para trás.
- A margem cai de forma suave por 1,5 s até zero. Não é um salto, nem um passo ruim.

### 5.4 Por que a recusa é legítima

- Pela equação do gás, s = u_g(U_L1). A margem é λ₂(U_L1) − u_g(U_L1): a diferença entre a velocidade da onda cinemática e a do gás **no fechamento estratificado do oleoduto**.
- Enquanto a margem é positiva as características da família 2 do oleoduto entram na frente: choque de Lax.
- Quando ela chega a zero a característica fica paralela à frente; além disso ela sairia da frente e a descontinuidade deixaria de ser admissível. A solução do problema de Riemann passa a conter uma **rarefação cinemática do lado do oleoduto, sônica na frente**.
- A junção só tem H4 e H7 com frente em choque. Não existe configuração para esse caso.

### 5.5 Classificação

| Causa possível | Veredito | Evidência |
|---|---|---|
| Hipótese da junção exclusiva do Chexal | **não** | o teste que falha só envolve o estado do oleoduto (fechamento estratificado) e a velocidade da frente; o lado do riser passa em todos os testes |
| Limite assintótico ou domínio do Bendiksen | **não** | riser com α ≤ 0,28 e Fr ≤ 1,29; fechamento cumprido a 6,7e-16 m/s; na frente o riser é só líquido, onde o fluxo não chama o fechamento |
| Jacobiano, globalização ou passo de tempo | **não** | o fixture recusa 13 tentativas com Δt de 1e-4 s para baixo, sempre no mesmo teste; a margem decai suavemente nos passos aceitos; com Δt/2 a falha é a mesma, no mesmo estado (tabela abaixo) |
| **Falta de solução admissível nas configurações implementadas** | **sim** | a condição de Lax da frente H7 é perdida; falta a configuração A do §4.4 |
| Falha constitutiva legítima do fechamento do riser | **não** | — |

**Sensibilidade a passo, esquema e malha** (riser Bendiksen; `B14_*`, `FX_BENBDF2_*`):

| Corrida | Eventos antes da parada (s) | Parada (s) | Motivo | α de U_L1 | s (m/s) | Margem (m/s) |
|---|---|---|---|---|---|---|
| N51, Euler, Δt 0,125 | SEAL 51,56 | 56,825 | 3621, face 53, teste H7 | 0,07458 | −4,873 | 5,4e-9 |
| N51, Euler, Δt 0,0625 | SEAL 25,08; PEN 27,20; SEAL 51,58 | 56,752 | 3621, face 53, teste H7 (2226 recusas, todas nesse teste) | 0,07463 | −4,901 | 1,0e-7 |
| N51, BDF2, Δt 0,125 | SEAL 24,43; PEN 28,06; SEAL 51,81 | 56,003 | colapso de Δt (§5.6) | 0,1526 | −3,992 | 2,85 |
| N51, Euler a partir do estado de parada do BDF2, com o diagnóstico do §5.6 | — | 56,003 + 0,764 | 3621, face 53, teste H7 | 0,07463 | −4,904 | 6,4e-8 |
| N101, Euler, Δt 0,125 (equilíbrio discreto próprio, `SS_BEN_N101`) | SEAL 25,18; PEN 27,16; SEAL 51,77 | 54,844 | 3621, face 103, teste H7 (2139 recusas, todas nesse teste) | 0,07491 | −4,958 | 1,6e-7 |

- **O estado de perda é o mesmo:** α(U_L1) = 0,0746 e s entre −4,87 e −4,90 m/s nas três corridas que chegam lá. É uma propriedade do estado do oleoduto, não do passo nem do esquema.
- O selo curto de 24–28 s que aparece com Δt menor ou com BDF2 é a fase marginal do §7: em Δt = 0,125 s com Euler o fluxo de gás encosta em zero perto de 26 s sem selar.
- **Leitura física (não demonstrada):** o alagamento do fim do oleoduto é o começo da penetração do líquido no oleoduto, etapa conhecida do ciclo SS1. Com Chexal ela não se desenvolve na janela simulada; com Bendiksen ela aparece no selo de 51,6 s.
- **Decisão:** nenhuma correção foi feita. Implementar a configuração transônica muda a matemática da junção (nova curva de onda, novo mapa, novo Jacobiano implícito, transições H7 ↔ nova configuração) e precisa da sua própria qualificação. Relaxar o teste λ₂(U_L1) > s seria aceitar uma descontinuidade não admissível.

### 5.6 Com BDF2: parada por massa de gás evanescente

`B14_BEN_BDF2_N51` para em 56,003 s com Δt = 9e-8 s e **sem** recusa 1621; a margem de Lax ainda é 2,85 m/s. Fixtures a partir do último estado aceito (`p05/U_benbdf2_stall_old.txt`):

| Fixture | Esquema | Resultado |
|---|---|---|
| `FX_BENBDF2_BDF2` | BDF2 | nenhum passo aceito; 16 tentativas recusadas; resíduo parado em 7,5e-8; nenhuma recusa de face |
| `FX_BENBDF2_BE` | Euler | idem: **não depende do esquema temporal** |
| `FX_BENBDF2_MOD_BE` | Euler, com U₂ da 1ª célula do riser trocado de 1,0e-21 para 1e-12 (**só diagnóstico; não é resultado**) | 38 passos, 0,764 s; depois recusa 3621 na face 53 com margem 6,4e-8 m/s e α = 0,0746 |

- **Mecanismo.** No estado parado a 1ª célula do riser tem U₂ = 1,0e-21 (adimensional). A busca linear limita o passo de Newton a λ ≤ 0,9·U_k/\|δU_k\| nas massas de fase. O δU₂ que sai do sistema linear tem o tamanho do arredondamento, muito maior que U₂. O λ inicial fica entre 1e-14 e 3,5e-10 nas 16 tentativas e o iterado não se move. No fixture de 56,82 s o λ inicial é 1 em todas as tentativas.
- O resíduo que sobra está no momento da última célula do oleoduto (3,3e-8) e, uniforme, nas células de líquido do riser (−7e-9).
- **Classificação:** globalização (regra de positividade com fase evanescente). Não é a causa da falha de 56,8 s e não a substitui: removida, a corrida chega à mesma perda da condição de Lax.
- **Por que aparece com BDF2:** nessa corrida o riser sela duas vezes e a base perde mais gás. As corridas Euler chegam à falha de Lax com a mesma célula em 4,2e-12 (Δt 0,125 s) e 1,5e-12 (Δt 0,0625 s), acima do nível em que a regra trava, mas não muito.
- **Não corrigido.** Um piso em U₂ é proibido. A correção legítima (tolerância absoluta da regra ligada ao arredondamento do sistema linear, ou tratamento explícito de célula sem gás) mexe na globalização e precisa de qualificação própria.

**Gate P0.5:** diagnóstico **PASS** (mecanismo identificado, fixture mínimo, binário rastreável, mesma falha com Δt/2); correção **BLOCKED** por falta de configuração. A parada do BDF2 tem causa identificada e correção **NOT_IMPLEMENTED**.

## 6. P1.1 — Reversão do líquido com Bendiksen

### 6.1 Reta de reversão

u_l = [(1 − αC_d)j − αU_d]/(1 − α) muda de sinal em j = αU_d/(1 − αC_d). Para θ = 72,75° (C_d = 1,1933; U_d = 0,3549 m/s):

| α | 0,05 | 0,10 | 0,20 | 0,30 | 0,40 | 0,4293 | 0,45 | 0,50 | 0,60 | 0,70 | 0,80 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| j em u_l = 0 (m/s) | 0,019 | 0,040 | 0,093 | 0,166 | 0,272 | 0,312 | 0,345 | 0,440 | 0,750 | 1,508 | 6,255 |

Abaixo da reta o líquido desce com o gás subindo.

### 6.2 Estados em contracorrente

32 estados (α = 0,30; 0,4293; 0,45; 0,60 e j de +0,4435 a −0,5 m/s):

| Regime | Estados | Hiperbólicos | λ₂ (m/s) | Soma de Wallis |
|---|---|---|---|---|
| cocorrente para cima | 5 | 5 | 0,59 a 0,88 | — |
| contracorrente (u_l < 0 < u_g) | 19 | 19 | 0,24 a 0,88 | 0,23 a 0,67 |
| gás descendo (j ≤ −0,3 m/s) | 8 | 8 | −0,003 a −0,24 | — |

- Dos 19 estados em contracorrente, 15 têm j ≥ 0 (a mistura sobe; o líquido desce em torno das bolhas); 4 têm j < 0.
- A soma de Wallis √j_g* + √\|j_l*\| fica abaixo da faixa usual de inundação (0,7 a 1,0). É compatibilidade, não validação.
- Os 8 estados com gás descendo têm λ₂ < 0: caem na região B do §4.4.

### 6.3 O estado em que o Chexal recusa

| Em α = 0,4293 e j = 0,4435 m/s | Chexal | Bendiksen |
|---|---|---|
| u_l | → 0⁻ (recusa 1071) | +0,112 m/s |
| u_g | — | 0,884 m/s |
| j para u_l = 0 | o próprio estado | 0,312 m/s |

Com Bendiksen aquele estado ainda é cocorrente. A reversão só começaria com j 30 % menor.

### 6.4 O que o solver alcançou e o que os dados permitem

- Na corrida Bendiksen (0 a 56,82 s) o menor u_l de célula do riser foi **+0,2365 m/s**. O solver nunca entrou em contracorrente com Bendiksen.
- **Suporte experimental:** a correlação vem de bolhas alongadas em líquido parado ou em movimento. O caso j = 0 (bolha de Taylor em líquido parado, com o filme descendo) tem base clássica. Como lei média de α até 0,6 em contracorrente, com medida de fração de vazio, não há dado nos materiais desta máquina. Dizer mais que isso exigiria o artigo original: **NOT_VERIFIED**.

**Gate P1.1:** mapa algébrico **PASS**; qualificação física da reversão **BLOCKED** (sem dado e sem corrida que chegue lá).

## 7. P1.2 — O re-selo curto depois da primeira penetração

### 7.1 Onde aparece

![Fluxo de gás na junção depois da primeira penetração](../validation/diagnostics/ss1_mesh_20261123/evidence/r14/viz/reseal.png)

`reseal_analysis.py` (`p12/reseal_analysis.json`). "Mínimo de G_g*" é o menor fluxo de gás na junção entre 0,3 s e 6 s depois da 1ª penetração; zero significa selo de novo.

| Esquema | Malha | Δt máx. (s) | 1ª PEN (s) | Mínimo de G_g* (kg/m²s) | Re-selo |
|---|---|---|---|---|---|
| Euler | N101 | 0,125 | 36,18 | 8,8e-3 | não |
| Euler | N201 | 0,125 | 36,28 | 1,07e-2 | não |
| Euler | N201 | 0,0625 | 36,03 | 8,2e-3 | não |
| Euler | N401 | 0,125 | 36,28 | 1,09e-2 | não |
| Euler | N401 | 0,0625 | 35,71 | 5,2e-3 | não |
| Euler | N401 | 0,03125 | 35,35 | 1,8e-4 | não |
| BDF2 | N101 | 0,125 | 35,81 | 7,5e-3 | não |
| BDF2 | N101 | 0,0625 | 35,83 | 7,1e-3 | não |
| BDF2 | N201 | 0,125 | 35,53 | 2,2e-3 | não |
| BDF2 | N201 | 0,0625 | 35,31 | 0 | **0,75 s** (37,55 → 38,30 s) |
| BDF2 | N201 | 0,03125 | 35,32 | 0 | **0,88 s** (37,55 → 38,43 s) |
| BDF2 | N401 | 0,125 | 35,41 | 0 | **0,88 s** (37,63 → 38,51 s) |
| BDF2 | N401 | 0,0625 | 35,18 | 0 | **2,63 s** (37,05 → 39,68 s) |
| BDF2 | N401 | 0,03125 | 35,12 | 0 | **2,85 s** (36,98 → 39,83 s) |

- O re-selo **não é exclusivo de N401**: aparece em N201 quando Δt cai para 0,0625 s.
- O Euler não sela de novo em nenhuma malha, mas o mínimo de G_g* cai com o refinamento (N401: 1,09e-2 → 5,2e-3 → 1,8e-4 a cada divisão de Δt por dois).

### 7.2 Mecanismo

Junção de `T4_BDF2_N401_dt0.0625` em torno da 1ª penetração (`p12/reseal_mechanism.json`):

| t − t_PEN (s) | Configuração | G_g* (kg/m²s) | G_l* (kg/m²s) | α do riser na face | g₀ | p na base do riser (kPa) |
|---|---|---|---|---|---|---|
| −0,22 | H7 | 0 | 542,2 | 0 | −2,75 | 301,00 |
| +0,10 | H4 | 2,8e-2 | 529,6 | 0,0222 | — | 301,11 |
| +0,88 | H4 | 1,7e-2 | 528,2 | 0,0143 | +0,86 | 301,43 |
| +1,63 | H4 | 3,1e-3 | 528,2 | 0,0031 | +0,22 | 301,79 |
| +1,88 | H7 | 0 | 528,0 | 0 | −0,04 | 301,90 |
| +3,63 | H7 | 0 | 528,2 | 0 | −3,78 | 302,79 |
| +4,38 | H7 | 0 | 532,9 | 0 | −1,25 | 303,13 |
| +4,64 | H4 | 1,5e-2 | 529,0 | 0,0131 | — | 303,23 |

- **Na 1ª penetração a coluna do riser ainda está crescendo:** a pressão na base sobe 0,45 kPa/s durante toda a janela.
- O gás que passa é um **filete**: 1e-2 a 3e-2 kg/m²s, contra 528 kg/m²s de líquido. Em 1,9 s passam cerca de 6e-5 kg de gás, desprezível diante dos 0,18 kg do sistema.
- O sinal desse filete é g₀, a diferença entre duas taxas quase iguais: a compressão do gás do oleoduto e o crescimento da coluna. g₀ decai, cruza zero (+1,88 s) e volta a ser positivo (+4,6 s), quando a penetração definitiva começa e G_g* passa a crescer.
- Euler e malhas grossas difundem o filete e o mantêm ligeiramente positivo; com menos difusão ele cruza zero. **O re-selo é a mesma fase marginal vista com menos difusão numérica, não um evento físico distinto nem um defeito do BDF2.**

### 7.3 Convergência

Duração do re-selo (BDF2); os instantes dos eventos têm a resolução do intervalo de gravação da junção, 0,125 s:

| Malha | Δt 0,125 s | Δt 0,0625 s | Δt 0,03125 s |
|---|---|---|---|
| N101 | não sela | não sela | — |
| N201 | não sela (mínimo 2,2e-3) | 0,75 s | 0,88 s |
| N401 | 0,88 s | 2,63 s | 2,85 s |

- **Em Δt a duração converge** em cada malha (N401: +1,75 s e depois +0,22 s).
- **Em malha não converge:** N101 não sela, N201 ≈ 0,9 s, N401 ≈ 2,9 s. Fechar isso exigiria N801.
- **O Euler caminha para o mesmo resultado:** em N401 o mínimo de G_g* é 1,09e-2, 5,2e-3 e 1,8e-4 kg/m²s para Δt = 0,125; 0,0625; 0,03125 s.
- O início do re-selo é estável: 1,9 a 2,2 s depois da 1ª penetração em todas as corridas que selam.
- As medidas do intervalo quase não mudam: entre Δt = 0,0625 e 0,03125 s, T varia 0,02 s e Δp 0,03 kPa (§8.5).

**Gate P1.2:** mecanismo **PASS**; existência do re-selo confirmada até Δt/4 em duas malhas; duração convergida em Δt e **não convergida em malha** (declarado).

## 8. P1.3 — BDF2 híbrido

### 8.1 Onde o esquema recua para Euler

`bdf2_steps.csv`, um registro por passo aceito:

| Corrida | Passos | Euler | Início | Evento H4↔H7 | Positividade | Rejeição | Em H7 | Selado, até 2 s do SEAL | Selado, depois |
|---|---|---|---|---|---|---|---|---|---|
| N201, Δt 0,125 | 582 | 36 (6,2 %) | 1 | 3 | 19 | 13 | 34 | 14 | 21 |
| N201, Δt 0,0625 | 1097 | 19 (1,7 %) | 1 | 5 | 0 | 13 | 16 | 13 | 4 |
| N401, Δt 0,125 | 579 | **82 (14,2 %)** | 1 | 5 | 66 | 10 | **77** | 31 | 48 |
| N401, Δt 0,0625 | 1425 | 89 (6,2 %) | 1 | 5 | 59 | 24 | 84 | 28 | 59 |
| N201, Δt 0,03125 | 2140 | 20 (0,9 %) | 1 | 5 | 0 | 14 | 17 | 12 | 5 |
| N401, Δt 0,03125 | 2298 | 32 (1,4 %) | 1 | 5 | 1 | 25 | 28 | 14 | 14 |

- **Os 82 passos de Euler de N401 estão quase todos na fase selada:** 77 em H7, 66 por positividade. Depois do SEAL a massa de gás da base do riser decai para zero e a extrapolação linear 2U^n − U^(n−1) de U₂ deixa de ser positiva; o esquema recua para Euler em vez de truncar.
- **Em N401 com Δt = 0,125 s a fase selada inteira (27,9 a 35,4 s) roda em Euler.** O painel inferior da figura do §7.1 mostra isso. Ali a ordem temporal é 1.
- Fora da fase selada o recuo é raro: 1 passo no início, 1 por troca de configuração, 1 ou 2 depois de uma penetração.
- **A fração de Euler cai com Δt:** em N401, 14,2 % → 6,2 % → 1,4 %; os recuos por positividade vão de 66 a 59 e a 1. Com Δt = 0,03125 s a fase selada já roda quase toda em BDF2 e sobram os recuos depois de rejeição (25).

### 8.2 Conservação

Fechamento do balanço de massa nas corridas BDF2 desta rodada: no máximo 8,2e-13 kg (líquido) e 8,4e-16 kg (gás), igual ao do Euler (8,0e-13 e 4,3e-16 kg).

### 8.3 Reinício

Teste `RSB_*` (N51, BDF2, passo fixo de 0,125 s): corrida contínua de 264 passos contra 240 passos + reinício + 24 passos. O reinício acontece em t = 30 s, com a junção selada (H7).

| Grandeza | Reinício contra a corrida contínua |
|---|---|
| checkpoint final | **não é bit a bit:** as 102 células diferem; relativo ≤ 6,3e-5 (U₁), 3,4e-2 (U₂, células quase sem gás), 8,3e-5 (U₃) |
| pressão na base, 1º passo depois do reinício | +45,1 Pa |
| 2º passo | −17,8 Pa |
| 24º passo (t = 33 s) | −0,34 Pa (1e-6 relativo) |

- **Causa:** o checkpoint guarda U^n (e a palavra baixa de U₁), mas não U^(n−1) nem o passo anterior. O reinício começa com um passo de Euler e a diferença é o erro desse passo, que decai.
- Com Euler o reinício é bit a bit (rodada 13, §2.4).
- Reinício bit a bit do BDF2: **NOT_IMPLEMENTED** (exige gravar U^(n−1), o Δt anterior e os incrementos do balanço).

### 8.4 Chexal e Bendiksen

- **Chexal:** todas as corridas BDF2 das seções 7 e 8 (N101 a N401).
- **Bendiksen** (`B14_BEN_BDF2_N51`): 480 passos aceitos, 468 em BDF2 e 12 em Euler (1 início, 3 eventos, 8 por positividade; 9 deles em H7); balanço de massa 6,7e-13 kg (líquido) e 2,2e-16 kg (gás). Para em 56,00 s pela massa de gás evanescente (§5.6). O BDF2 roda com Bendiksen até onde a junção e a globalização deixam; não desbloqueia nada.

### 8.5 Efeito no 1º intervalo do SS1 (atualiza o §9 da rodada 13)

| Esquema | Malha | Δt máx. (s) | T (s) | Δp na base (kPa) |
|---|---|---|---|---|
| BDF2 | N101 | 0,125 | 37,302 | 42,202 |
| BDF2 | N101 | 0,0625 | 37,326 | 42,249 |
| BDF2 | N201 | 0,125 | 37,609 | 42,676 |
| BDF2 | N201 | 0,0625 | 37,658 | 42,781 |
| BDF2 | N201 | 0,03125 | 37,664 | 42,792 |
| BDF2 | N401 | 0,125 | 37,705 | 42,801 |
| BDF2 | N401 | 0,0625 | 37,765 | 42,925 |
| BDF2 | N401 | 0,03125 | 37,781 | 42,958 |
| Euler | N401 | 0,125 | 36,961 | 41,242 |
| Euler | N401 | 0,0625 | 37,445 | 42,174 |
| Euler | N401 | 0,03125 | 37,644 | 42,611 |

T é a diferença entre o primeiro e o último SEAL (os dois selos longos), com o instante de cada um pela mesma estimativa refinada da rodada 13 (`p12/interval_table.json`). Δp é a excursão da pressão na base do riser entre eles.

- **Passo de tempo, N401.** BDF2: incrementos de +0,060 e +0,016 s em T e de +0,124 e +0,033 kPa em Δp ao dividir Δt por dois (razão 3,8: ordem 2); limite ≈ 37,79 s e 42,97 kPa. Euler: razão 2,1 a 2,4 (ordem 1); extrapolado ≈ 37,78 s e 43,00 kPa. **Os dois esquemas concordam no limite.**
- **Malha, com o tempo convergido.** N101 → N201 → N401: 37,33 → 37,67 → 37,79 s e 42,25 → 42,79 → 42,97 kPa (razão ≈ 3). Extrapolado: **T ≈ 37,85 s e Δp ≈ 43,05 kPa** (indicativo; três malhas).
- Os limites da rodada 13 (37,75 s; 42,85 kPa) vieram só de Δt = 0,125 s e estavam 0,3 % e 0,5 % baixos: naquele passo a fase selada das malhas finas roda em Euler (§8.1).
- Continua sendo o transiente de partida, não um ciclo. Não se compara com Baliño.

**Gate P1.3: PASS** com a ressalva de que, com Δt = 0,125 s, a fase selada das malhas finas roda em Euler; a ordem 2 só volta com Δt menor.

## 9. P1.4 — MUSCL no solver: NOT_IMPLEMENTED

Nada foi feito além do protótipo isolado da rodada 13 (reconstrução `MEQ`, ordem 2 assintótica). A investigação do Bendiksen não dependeu dele, como pedido. A integração continua pendente: reconstrução compatível com o equilíbrio com vazão dentro do resíduo, Jacobiano e tratamento das faces vizinhas da junção.

## 10. P2 — Ciclos SS1 com Bendiksen: BLOCKED

- **Feito como pedido:** equilíbrio discreto próprio do riser Bendiksen (`SS_BEN_N51`) mais a semente de 250 Pa; numérica das campanhas; nenhum parâmetro calibrado.
- **Resultado:** um único SEAL em 51,56 s e parada em 56,82 s na face da junção (§5). **Nenhum ciclo completo.**
- **Não há** período, amplitude nem comparação com Baliño (T_exp = 85,6 s; Δp_exp = 0,51 bar). Qualquer número tirado dos 56,8 s seria de transiente.
- **Com Chexal** a situação é a da rodada 13: todas as corridas param na recusa 1071 logo depois do 2º SEAL.

| O que desbloqueia | Onde |
|---|---|
| configuração transônica do lado do oleoduto (região A) | §4.4, §5 |
| configuração com a onda cinemática do riser descendo (região B) | §4.4 |
| tratamento do fechamento perto de α_c ≈ 0,84 na expulsão do gás | §3.2 |
| para Chexal: fechamento em contracorrente além de j_l = 0 | rodada 13, §7 |

## 11. Visualização

Todas as figuras usam saídas do solver; nenhuma grandeza é reconstruída fora do modelo 1-D. Em [evidence/r14/viz/](../validation/diagnostics/ss1_mesh_20261123/evidence/r14/viz/):

| Arquivo | Conteúdo |
|---|---|
| `ben/timeseries_matplotlib.png` | séries Chexal × Bendiksen (N51): pressões, fluxos na junção, α na saída, massas, configuração H4/H7 |
| `ben/spacetime_N51_BENDIKSEN_p_mpl.png`, `..._alpha_mpl.png` | mapas espaço–tempo de p e α da corrida Bendiksen |
| `velocity/spacetime_N51_BENDIKSEN_ug.png`, `..._ul.png` e os mesmos para Chexal | mapas espaço–tempo de u_g e u_l |
| `velocity/reversal_N51_BENDIKSEN.png`, `reversal_N51_CHEXAL.png` | regiões de contracorrente (u_l < 0): nenhuma célula com Bendiksen |
| `ben/ss1_3d_N51_BENDIKSEN_alpha.mp4`, `.gif` e quadros `.png` | α do modelo 1-D sobre a geometria 3-D (raio exagerado), até o último estado válido |
| `lax_margin.png` | margem de Lax da frente H7, Chexal × Bendiksen |
| `reseal.png` | fluxo de gás na junção depois da 1ª penetração (Euler × BDF2) e posição dos passos de Euler do BDF2 |
| `reseal/timeseries_matplotlib.png` | séries Euler × BDF2 nas malhas N201 e N401, Δt = 0,125 e 0,03125 s |

As linhas tracejadas das séries marcam H4 → H7 (SEAL) e H7 → H4 (PEN) na resolução do passo aceito.

## 12. Regressões

`RES/r14/env_final/summary.txt` (cópia em `evidence/r14/env_final/`); script `RES/r14/tools_final_regr14.sh`. Binário `ea3fddf7…` (release) e `62a49068…` (`check_all`, depuração com todos os avisos).

| Verificação | Resultado |
|---|---|
| compilação release e `check_all` | sem erro |
| `make test` (Fortran) | 31/31 |
| testes Python (`tests/`) | 123, OK |
| testes de deck (`test_make_deck.py`) | OK |
| testes do preflight (`test_preflight.py`) | 16/16 |
| testes de CLI (`tests/*_cli.py`) | 8/8 |
| **default** (N51, 20 s) contra `R0_N51_dt0.125_T20` | `monitor`, `conservation`, `fields`, `boundary_conditions`, `junction_transmission`, `momentum_ledger`, `checkpoint`, `rejected_proposals` **byte-idênticos**; `steps` (colunas 1–12) e contrato iguais |
| opções `ASSEMBLED`, `COMPLEX_STEP`, `PIECEWISE`, `DELTA`, `PRESSURE`, `MEMO`, `NEWTON` (cache), `SPLIT`, `BDF2` | cada uma bit a bit igual à corrida de opção da rodada 13 (`monitor`, `checkpoint`, `junction_transmission`) |
| `PICARD`; `COUPLED` + `SPLIT` | `monitor` bit a bit igual ao da rodada 13 |
| **cache com troca de fechamento:** riser Bendiksen, 30 s, `MEMO` contra `OFF` | `monitor`, `checkpoint`, `junction_transmission`, `fields` bit a bit iguais |
| diagnósticos desta rodada são só de escrita | `T4_BDF2_N401_dt0.125` (binário com os diagnósticos) = `T3_BDF2EXT_N401_dt0.125` (binário da rodada 13) nos cinco arquivos; `LAX_BEN_N51` = `BEN_N51_dt0.125` idem |

- A chave do cache é (α, tolerância) da inversão α → γ do fechamento estratificado. Nem o fechamento do riser nem os seus parâmetros entram nessa função; trocar o fechamento não pode devolver um valor velho. O teste com Bendiksen confirma.
- Decks: nenhum deck do repositório foi alterado; todas as corridas novas usam decks derivados pelo preflight.

## 13. Matriz de status

| Item | Subitem | Status |
|---|---|---|
| P0.1 | binário final ↔ commit `358c2de` | **PASS** |
| P0.1 | classificação dos 87 manifestos | **PASS** (26 / 41 / 14 / 6 / 0) |
| P0.1 | casos decisivos refeitos | **PASS** |
| P0.1 | proveniência de `OP_STALL_h1e-7` e `OP_STALL_h1e-5` | **NOT_VERIFIED** |
| P0.2 | implementação × transcrição do projeto de BBN2010 | **PASS** |
| P0.2 | conferência nas páginas de BBN2010 e de Bendiksen (1984) | **NOT_VERIFIED** |
| P0.2 | o modelo de referência trata a reversão do líquido? | **NOT_VERIFIED** |
| P0.3 | α → 0⁺, recuperação, autoestrutura | **PASS** |
| P0.3 | α → 1⁻ | **PASS** (o limite não existe; singular em α_c ≈ 0,84) |
| P0.3 | troca de ramo em Fr = 3,5 | **PASS** (caracterizada; recusa legítima; não exercitada no SS1) |
| P0.3 | compatibilidade com `DELTA` | **PASS** |
| P0.3 | compatibilidade com `PRESSURE` | **PASS** (mesma trajetória a 1e-7 Pa) |
| P0.4 | auditoria das dependências do Chexal | **PASS** |
| P0.4 | interface constitutiva compartilhada | **PASS** (já existia) |
| P0.4 | contagem de ondas, g₀, Rankine–Hugoniot, continuidade | **PASS** |
| P0.4 | junção qualificada com Bendiksen em todo o domínio | **BLOCKED** (regiões A e B) |
| P0.4 | resultados com Chexal preservados | **PASS** |
| P0.5 | reprodução com binário rastreável e fixture mínimo | **PASS** |
| P0.5 | classificação da causa | **PASS** |
| P0.5 | correção | **BLOCKED** |
| P0.5 | mesma falha com Δt/2 e a partir do estado do BDF2 | **PASS** |
| P0.5 | mesma falha em N101 | **PASS** (α = 0,0749; s = −4,96 m/s; para 3,1 s depois do selo, contra 5,3 s em N51: a célula que alaga tem metade do tamanho) |
| P0.5 | parada do BDF2 por massa de gás evanescente | diagnóstico **PASS**; correção **NOT_IMPLEMENTED** |
| P1.1 | reta de reversão, hiperbolicidade, Wallis | **PASS** |
| P1.1 | qualificação física da reversão | **BLOCKED** |
| P1.2 | mecanismo do re-selo | **PASS** |
| P1.2 | convergência da duração | em Δt: **PASS**; em malha: **FAIL** (N201 0,9 s; N401 2,9 s; exigiria N801) |
| P1.3 | distribuição dos passos de Euler, conservação | **PASS** |
| P1.3 | reinício bit a bit do BDF2 | **NOT_IMPLEMENTED** (a diferença é o erro de um passo de Euler: 45 Pa, 0,34 Pa 3 s depois) |
| P1.3 | BDF2 com Bendiksen | roda até 56,00 s; além disso **NOT_VERIFIED** (§5.6) |
| P1.4 | MUSCL no solver | **NOT_IMPLEMENTED** |
| P2 | ciclos com Bendiksen | **BLOCKED** |
| P2 | comparação com Baliño | **BLOCKED** |
| Visualização | séries, mapas, contracorrente, H4/H7, Euler/BDF2, PNG/GIF/MP4 | **PASS** |
| Regressões | default, opções, cache com troca de fechamento | **PASS** |

## 14. Comandos, binários, manifestos e commits

**Binários (`RES/bin`):**

| Arquivo | sha256 | Código |
|---|---|---|
| `prims_f_c358c2de` | `545a4e736b1dbb548f19f2bf063323574c5e09e3894d0bb52a1113e198d9f7b1` | commit `358c2de`, reconstrução limpa |
| `prims_f_r14a` | `2c0cf69549849d6f55bc1c8019463dadd9c27248b5f491519514a169f7d89ef7` | + `PRIMS_SEAL_WAVE_OUT` |
| `prims_f_r14b` | `5bb47ba2b3f24ea8845c295180907f283fc92df2c24d078c3bc401daa79b5d51` | + margem de Lax e `bdf2_steps.csv` |
| `prims_f_r14c` = `prims_f_r14_final` | `ea3fddf7f606f8350f7cb8f615cda1fef7987628cd01768ce9bdcff486c10e1b` | + `PRIMS_SEAL_LAX_OUT` = código do commit `39ba635` |

**Manifestos:** 49 nesta rodada (`RES/r14/decks/*.manifest.json`; cópia em `evidence/r14/manifests/`), todos por `run_preflight.sh`. Cada um grava o sha256 do binário e do deck, o SHA Git e o estado do código-fonte.

```bash
D=validation/diagnostics/ss1_mesh_20261123
# toda corrida: preflight + manifesto + corrida vigiada
BIN=$RES/bin/prims_f_r14_final BASE=<deck-base> RUNS=$RES/r14/runs DECKS=$RES/r14/decks \
  $D/run_preflight.sh <ID> <tempo-máx-s> chave=valor ...
# P0.1: auditoria dos binários
python3 $D/binary_audit.py $RES/r13/decks $RES/r13/runs $RES/r14/runs $RES/r14/p01/binary_audit
# P0.3 e P1.1: limites e mapa de reversão do Bendiksen (40 dígitos)
python3 $D/bendiksen_limits.py $RES/r14/p03/bendiksen_limits.json $RES/r13/runs/BEN_N51_dt0.125
# P0.5: fixture mínimo e margem de Lax
PRIMS_SEAL_WAVE_OUT=wave.csv BASE=$RES/r13/decks/BEN_N51_dt0.125.nml ... \
  $D/run_preflight.sh FX_BEN_FAIL 14400 "initial_u_file='p05/U_ben_fail_old.txt'" time_dim=0.05 dt_start_s=1e-4
PRIMS_SEAL_LAX_OUT=lax.csv BASE=$RES/r13/decks/BEN_N51_dt0.125.nml ... $D/run_preflight.sh LAX_BEN_N51 14400
python3 $D/plot_lax_margin.py lax_margin.png lax_margin.json "Bendiksen N51"=lax_BEN_N51.csv "Chexal N51"=lax_CHEXAL_N51.csv
# P1.2 e P1.3: re-selo e passos de Euler do BDF2
python3 $D/reseal_analysis.py reseal_analysis.json reseal.png "BE N401 dt0.125"=<corrida> "BDF2 N401 dt0.125"=<corrida> ...
```

**Commits locais (sem push):** `39ba635` (diagnósticos e ferramentas), `0302f2c` (este relatório e a evidência), mais o commit do handoff.

## 15. Referências

- Baliño, J. L.; Burr, K. P.; Nemoto, R. H. (2010). *Modeling and simulation of severe slugging in air–water pipeline–riser systems.* Int. J. Multiphase Flow 36, 643–660. DOI 10.1016/j.ijmultiphaseflow.2010.04.003. **PDF não disponível nesta rodada;** usada a transcrição do projeto (eqs. 32–36, p. 647; tab. 3, p. 653).
- Bendiksen, K. H. (1984). *An experimental investigation of the motion of long bubbles in inclined tubes.* Int. J. Multiphase Flow 10, 467–483. **Não consultado nesta rodada.**
- Burr, K. P. *Sistema oleoduto–riser* (`sistema_oleoduto_riser.pdf`), documento do modelo conservativo.
- Relatórios anteriores: [rodada 13](PRIMSF_R13_FULL_NEWTON_BDF2_MECHANISTIC_COUNTERCURRENT.md), [rodada 12](PRIMSF_R12_JACOBIAN_H7_MUSCL_COUNTERCURRENT_QUALIFICATION.md); [BENCHMARK_REFERENCE.md](BENCHMARK_REFERENCE.md); [IMPLEMENTATION_PHYSICS.md](IMPLEMENTATION_PHYSICS.md).
