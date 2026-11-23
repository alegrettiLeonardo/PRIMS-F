# PRIMS-F — Rodada 11: proveniência, Jacobiano global, Chexal/Roe/PIECEWISE, H7, MUSCL e SS1

Rodada de 23/11/2026 — máquina `BRJGSD461043` (WSL `weg-linux`).

- **Branch:** `implementation/ss1-mesh-muscl-countercurrent-20261123`; HEAD inicial `79cca57` (rodada 10: `bd23f44`, `84f6668`, `79cca57`).
- **Sem push, MR ou merge;** `main` (`f3717dd`) e PR #5 intocados.
- **Evidência bruta:** `RES/r11` (`RES = ~/Documentos/PRIMS-F-ss1-mesh-results-20261123`); cópias leves em [evidence/r11/](../validation/diagnostics/ss1_mesh_20261123/evidence/r11/).

**Não mudou:** EOS, propriedades, geometria, contornos, as equações dos fechamentos (Chexal–Lellouche, estratificado, Fanning), as recusas físicas (inclusive `CHEXAL_DOMAIN` 1071 da contracorrente inclinada), `tol_res = 1e-10` e o default (§9).

**Opções novas (opt-in):**
1. `newton_jacobian = 'UPGRADE_FD' | 'ASSEMBLED'`: matriz de Newton (§4).
2. `junction_t1_acoustic_substeps = M` (com PIECEWISE): sub-passos da curva acústica, referência integral (§5).

**Diagnósticos novos (somente escrita, por ambiente):**
- `PRIMS_PARSE_ONLY_OUT`, `PRIMS_REFUSE_EXISTING_OUT`, `PRIMS_JACOBIAN_CHECK_OUT`, `PRIMS_ROE_AUDIT_OUT`, `PRIMS_PIECEWISE_EVENTS_OUT`.

**Correção de código:** o passo complexo do Chexal passa a recusar α = 0 e α = 1 (§2).

## Resumo executivo

1. **O bloqueio numérico do N201 foi removido sem tocar na física.**
   - O 2070 vinha do fallback do Jacobiano completo por diferenças, que não tem passo admissível e resolúvel em U₂ ≈ 1e-22 sob a ponte H7.
   - O flag "pegajoso" da escalada repetia o 2070 até Δt_min.
   - `newton_jacobian='ASSEMBLED'` mantém a matriz montada, que é a derivada exata do resíduo LAGGED (validada coluna a coluna, mediana 8,4e-10).
   - O N201 passa de 35,41 s a **65,32 s** e completa SEAL → PEN → BLOW → SEAL2.
2. **Em todas as malhas e Δt ≤ 0,25 s o SS1 para no mesmo ponto físico:** a recusa Chexal da contracorrente inclinada (64,4–65,3 s). Não há dado primário (D ≈ 50 mm) que sustente um fechamento: **P2 BLOCKED**. Não há ciclo-limite nem comparação válida com Baliño.
3. **1º SEAL convergente** (≈ 27,5 ± 0,3 s, indicativo). Os eventos seguintes convergem a 1–2 % por nível, sem regime assintótico demonstrado.
4. **Qualificações:**
   - passo complexo por ramo (≤ 6e-14; quinas recusadas; correção α = 0/1);
   - Roe (700 faces hiperbólicas; \|A\| até cond(R)·ε);
   - PIECEWISE (cruza Re_g = 2300 na partida; LINEAR erra 66 Pa e PW 26 Pa contra a curva integral, só na onda inicial).
5. **Proveniência:** 43 decks auditados pelo que o solver lê. 9 inválidos foram reproduzidos, e duas conclusões da rodada 9 foram corrigidas ou retiradas. Ficam proteções automáticas.
6. **Não feito:** incógnitas δp/δρ (patamar H7, agora custo e não bloqueio) e MUSCL implícito.

## 1. P0.1 — Proveniência: os 43 decks

### 1.1 Valores efetivamente lidos pelo solver

- [deck_audit.py](../validation/diagnostics/ss1_mesh_20261123/deck_audit.py) lê cada deck re-derivado (≥ 2 linhas `! derived from`) com o **próprio solver** em modo `PRIMS_PARSE_ONLY_OUT`: escreve `write(nml=PARAMS)` e para antes de criar diretório.
- Compara os overrides pedidos (linha de proveniência mais nova) com o valor lido, e registra:
  - `out_dir`, `initial_u_file`, `time_dim`;
  - malha (`nodes`, `n_riser`), `dt_max_s`, `dt_start_s`, `tol_res`;
  - opções T1/selo/α₀/Chexal/curva acústica, `dissipation_mode`, fechamentos, `jac_dissipation_fd` e `newton_jacobian`;
  - o sha256 do deck.
- Varridos `RES` e `validation/`:
  - 79 decks re-derivados; 48 com override perdido;
  - destes 48, 43 anteriores à correção da rodada 10, mais 5 cópias de evidência feitas depois dela e 1 deck sintético de teste.

| Grupo | Decks | Chave perdida | Classe | Efeito / reprodução |
|---|---|---|---|---|
| Sondas g(z)/Newton da rodada 9 (`r9/p02/*/probe_*`, mais 3 cópias em `evidence/r9`) | 9 | só `out_dir` | **VALID** | As sondas param antes da integração e escrevem a evidência no CSV nomeado por ambiente. Só `closure_contract`/`run_metadata` de `r8/p02/*/out_probe` foram reescritos (sem valor de evidência). |
| Sondas da rodada 10 (`r10/p02/*`, `r10/p05/*`) | 25 | só `out_dir` | **VALID** | Idem. As opções sob teste estavam no corpo (acrescentadas), conferidas pelo solver. |
| Rodada 9 `scan_{DIRECT,ASYMPTOTIC}` | 6 | `initial_u_file` | **INVALID → REPRODUCED** | O "segmento U_old → U_trial" partiu de U_trial (degenerado). Refeito em `r11/p01/r9_segment` (tabela 1.2). |
| Rodada 9 `ASY_N201_prepare/scan_{ckpt,old,trial}` | 3 | `out_dir`, `initial_u_file`, `time_dim` | **INVALID → REPRODUCED** | Varreram o estado t = 0. Refeito na rodada 10 (`r10/p03/ASY_N201_9323`): conclusão invertida. |

Matriz completa, deck a deck: [deck_matrix_43.csv](../validation/diagnostics/ss1_mesh_20261123/evidence/r11/p01/deck_matrix_43.csv) (sha, chaves perdidas, valores efetivos, classe, motivo, reprodução).

**Campanhas:** todas de primeira geração (`run_case.sh` a partir do deck-base). Nenhuma foi afetada pelo defeito.

**Diretórios sobrescritos:**

| Diretório | O que aconteceu | Estado |
|---|---|---|
| `runs/ASY_P250_N201` | contrato/metadados reescritos às 09:00:41 da rodada 9 | **restaurados** a partir do deck original com o binário da rodada 9. Única diferença: `input_file`. Dados (08:58) intactos (mtime verificado). |
| `runs/CSPWA_P250_N201` (rodada 10) | sobrescrito | **REPRODUCED**: regenerado, `run_status` idêntico |

### 1.2 Conclusões corrigidas

| Conclusão (rodada) | Antes | Corrigida |
|---|---|---|
| "9323 não se reproduz no estado congelado" (9) | sem teste (varredura de t = 0) | **retirada**: reproduz-se (face 204, 1323 com FD, 0/401 com CS) — rodada 10 §3.1 |
| Segmento U_old → U_trial, N101_dt0.25, DIRECT (9) | "0/2001 falhas" | **23/2001 falhas** (1625/1627). ASYMPTOTIC: 0/2001. |
| Continuidade DIRECT × ASYMPTOTIC, N101 (9) | 0 | **1,6e-12**. N201: 4,2e-13; N51: 0 (inalterados). |
| Segmentos N51 e N201 (9) | sem falhas, span 0 | sem falhas; span de F₃ de 2,8e-7 (N51) e 0 (N201) |

A conclusão qualitativa da rodada 9 (ASYMPTOTIC elimina 1625/1627 nas fixtures) se mantém. Os números do segmento mudam.

### 1.3 Proteção automatizada

| Proteção | Comportamento |
|---|---|
| `make_deck.py` | nunca edita comentários; substitui **todas** as atribuições do corpo (o namelist mantém a última); relê o corpo e sai com status 3 se algum override não estiver efetivo; `--manifest=` grava JSON com overrides, valores efetivos e sha256 do deck-base, do deck e do `initial_u_file`. Decks de primeira geração saem byte-idênticos aos da rodada 10 (verificado contra o deck de campanha). |
| Solver | `PRIMS_PARSE_ONLY_OUT` (manifesto do lido); `PRIMS_REFUSE_EXISTING_OUT=1` recusa `out_dir` com `closure_contract.txt` (status 4, nada escrito) |
| [test_make_deck.py](../validation/diagnostics/ss1_mesh_20261123/test_make_deck.py) | 6 testes: re-derivação, duplicatas, saída de 1ª geração inalterada, manifesto, valores lidos pelo solver num deck re-derivado, recusa de diretório existente |

**Gate P0.1: PASS** (43/43 classificados; conclusões inválidas corrigidas ou retiradas).

## 2. P0.2 — Qualificação do passo complexo (Chexal)

**Pontos não suaves do resíduo cocorrente** (`chexal_residual_cocurrent_cs`):

| # | Ponto | Bit / onde |
|---|---|---|
| 1 | max(Re_g, Re_l) | bit 0 |
| 2 | teto de b₁ = 0,8 | Re = 6e4·ln 4 ≈ 83 178 (bit 1) |
| 3 | teto L = 1 | α = 0,733 vertical; 0,822 horizontal (bit 3) |
| 4 | formas de C₂ | só densidades (bits 4/5) |
| 5 | C₄ | só D (bit 6) |
| 6 | teto C₃ = 0,5 | Re_l ≈ 83 178, coincide com o 2 quando Re = Re_l (bit 7) |
| 7 | \|Re_l\| | unilateral em j_l = 0 |
| 8 | α^0,45, α^0,6, α^0,05 e (1 − α)^b₁ | derivadas infinitas em α = 0 e α = 1 |

- **Correção:** o item 8 não era protegido na rodada 10. O passo complexo em α = 0 exato daria um número dependente de h. Agora `chexal_residual_cocurrent_cs` só atua em 0 < α < 1; nos extremos, o método legado é mantido.

**Teste** ([chexal_cs_branch_test.f90](../validation/diagnostics/ss1_mesh_20261123/chexal_cs_branch_test.f90) + [.py](../validation/diagnostics/ss1_mesh_20261123/chexal_cs_branch_test.py), `RES/r11/p02/cs_branch.json`):
- 100 estados, em cada lado de cada troca, a distâncias relativas δ = 1e-2…1e-10 e exatamente nela;
- α → 0⁺ (1e-1…1e-18) em θ = 90/60/30/10/1° da horizontal;
- pressões (ρ_g 1,2/4/8 kg/m³) e velocidades extremas do domínio ar–água qualificado;
- contracorrente; α = 0 e 1; derivadas direcionais aleatórias;
- referência: transcrição **independente** de 60 dígitos (`scripts/generate_chexal_reference.py: coeff`).

| Grupo | Passo complexo (rotina) | Caminho do solver com CS (`chexal_derivatives_si`) | Caminho FD legado |
|---|---|---|---|
| α → 0⁺ (35) | ≤ 2,1e-15 | ≤ 2,1e-15; 0 recusas | ≤ 3,1e-12 |
| Re_g = Re_l (11) | ≤ 2,2e-15 fora de δ = 0; em δ = 0: unilateral (0,38 do valor central) | ≤ 2,2e-15; **recusa** δ = 0 e \|δ\| = 1e-10 | ≤ 2,1e-9; 5 recusas |
| Tetos b₁/C₃ (11) | ≤ 6,5e-16 fora de δ = 0 | ≤ 6,5e-16; recusa δ = 0 e −1e-10 | ≤ 2,4e-10; 5 recusas |
| Teto L vertical/horizontal (27) | ≤ 6,3e-14 fora de δ = 0 | ≤ 6,3e-14; recusa δ = 0 | ≤ 1,4e-6; 3 recusas |
| j_l → 0⁺ (4) | ≤ 1,3e-14 | ≤ 3,6e-15 | ≤ 3,4e-12 |
| ρ_g e velocidades extremas (9) | ≤ 5,2e-14 | ≤ 5,4e-16 | ≤ 7,5e-13 |
| Contracorrente; α = 0; α = 1 | **declinado** (67) | recusado | recusado |

**Leitura:**
- Em todo ponto onde o ramo é analítico, a derivada do solver concorda com a referência até o arredondamento, nas parciais e nas direcionais.
- Sobre a troca exata a derivada não existe. Ali o passo complexo daria a derivada unilateral, mas o caminho do solver a **recusa** (sonda de assinatura ±1e-10), sem atravessar a quina.
- Nomenclatura correta: **derivada exata (até arredondamento) do ramo analítico selecionado, com recusa explícita dos pontos não diferenciáveis**. Não é "derivada da função" nas quinas.

**Gate P0.2: PASS.**

## 3. P0.3 — Dissipação e decomposição de Roe

Auditoria independente ([roe_audit.py](../validation/diagnostics/ss1_mesh_20261123/roe_audit.py), mpmath 50 dígitos):
- para cada face regular, a matriz de Roe por caminho A, o \|A\| do solver (`roe_absA_from_A`) e os estados/fluxos extremos (`PRIMS_ROE_AUDIT_OUT`, binário de diagnóstico);
- a face T1 é excluída (tem solver de Riemann próprio).

| Estado | Faces | max \|Im λ\|/\|λ\| | max ‖\|A\|_solver − R\|Λ\|R⁻¹‖_F / ‖·‖ | max cond(R) escalado | defeito de secante (informativo) |
|---|---|---|---|---|---|
| N201, 35,412 s (11 faces com U₂ ≤ 1e-12, mín. 2,7e-22) | 400 | **0** | 9,8e-10 (nas faces quase monofásicas; ≤ 1e-13 nas demais) | 1,2e6 (quase monofásicas) | 9e-12 (θ igual); 7e-8 (curvas) |
| N101, 65,17 s (na recusa de contracorrente) | 200 | 0 | 8,4e-14 | 9,3e4 | 1,3e-9 / 3,8e-4 |
| N51, t = 0 (default) | 100 | 0 | 6,8e-14 | 5,7e4 | 3,9e-4 / 2,1e-6 |

**Leitura:**
- **Hiperbólico em todas as faces**, inclusive U₂ ~ 1e-22.
- O \|A\| do solver é R\|Λ\|R⁻¹ até cond(R)·ε. A cond(R) cresce para 1e6 quando α → 0: dois autovetores se aproximam. O erro de 1e-9 está no nível previsto por esse condicionamento, não acima.
- A "secante" de Roe é a média de caminho por quadratura de Gauss (3 pontos): o defeito é erro de quadratura (1e-12…4e-4). O código documenta que não reivindica secante exata. Não é gate.
- A matriz de Roe **não** foi substituída pelo Jacobiano pontual.
- **Sensibilidade aos ramos Chexal:** coberta pela §2 (a derivada que entra em A é a do ramo, recusada nas quinas).

**Gate P0.3: PASS.**

## 4. P0.4 — Jacobiano global consistente (`newton_jacobian='ASSEMBLED'`)

### 4.1 Derivação

- Com `dissipation_mode='LAGGED'`, toda face regular do resíduo é F̂ = ½(F(U_L) + F(U_R)) − ½ D_old (U_R − U_L).
  - D_old é **congelada** no estado antigo, tanto no resíduo quanto na `differentiate` por diferenças (`module_simulate_pipe_riser.f90`, `basic`, `dissipation_matrix`).
- Logo ∂F̂/∂U_L = ½(A(U_L) + D_old) e ∂F̂/∂U_R = ½(A(U_R) − D_old) **exatamente**, com A = ∂F/∂U pontual.
  - O A pontual usa a derivada do fechamento qualificada na §2.
- A face T1/H4/H7 usa o Jacobiano implícito (teorema da função implícita, rodada 6). As células usam B = I − Δt ∂S/∂U.
- A matriz montada pelo solver (`jac_dissipation_fd=.false.`) é, portanto, **a derivada do resíduo LAGGED verdadeiro**.
- **O caminho legado `UPGRADE_FD`:**
  - troca essa matriz pelas diferenças completas a partir da iteração 7 ou após falha de busca linear;
  - **o flag só volta ao valor pedido quando um passo é aceito** (`module_simulate_pipe_riser.f90`, l. ≈ 2383);
  - depois da primeira escalada, toda nova tentativa com Δt menor começa com o FD completo;
  - em U₂ = 1,8e-22 não existe passo admissível e resolúvel (§3.3 da rodada 10): o 2070 se repete até Δt_min. Esse é o término observado.
- **`ASSEMBLED`:** nunca escala; mantém a matriz montada. Não perturba massas de fase.
  - Exige `dissipation_mode='LAGGED'` e `jac_dissipation_fd=.false.`; recusa o resto.
  - O resíduo, `tol_res` e o teste de aceitação não mudam.

### 4.2 Validação no estado congelado de 35,412 s

`PRIMS_JACOBIAN_CHECK_OUT`:
- cada coluna da matriz montada contra as diferenças centrais do **resíduo verdadeiro** (`assemble`), com h e h/4;
- passos limitados a U/4 nas massas;
- Δt = 4e-4 adimensional (≈ 9,5 ms, como os passos rejeitados);
- identidade removida dos dois lados;
- 1206 colunas = 402 células × 3 (`RES/r11/p04/jc_full.csv`).

| Medida | Resultado |
|---|---|
| Amostras inadmissíveis | **0** |
| Colunas resolúveis (diferença acima do arredondamento) | 1203: erro mediano **8,4e-10**; colunas de duto 1e-11…1e-9; junção (201/202) ≤ 1,5e-5 |
| Colunas U₂ do riser (U₂ = 2e-18…2e-14) | erro decresce monotonicamente com U₂ (5e-2 → 1,7e-3 → 6,8e-4 → 7,5e-5 → 9e-6 → 2e-6): a diferença converge para a coluna montada à medida que o sinal emerge do arredondamento |
| Colunas não resolúveis | 3 (U₂ ≤ 1,8e-19): nenhuma diferença do resíduo em dupla precisão as resolve. É o mesmo limite que derruba o fallback FD. |
| Entradas fora da banda tridiagonal | **0** (estrutura esparsa confirmada) |

### 4.3 Fixture e campanha

| Caso | `UPGRADE_FD` (legado) | `ASSEMBLED` |
|---|---|---|
| Reinício de 0,5 s do estado de 35,412 s | 2070 após 15 passos (0,070 s) | **COMPLETED** 0,5 s: 52 aceitos, 2 rejeitados, 317 iterações de Newton |
| Campanha N201 (CS + PIECEWISE, Δt 0,125) | 35,412 s: 2070 | **65,317 s**: completa o 1º intervalo; para na recusa física 1071 (§6) |

**Gate P0.4: PASS.**
- Jacobiano construído e validado no estado de 35,412 s, sem perturbações inadmissíveis.
- Newton converge no resíduo conservativo verdadeiro (`tol_res = 1e-10`).
- O bloqueio dinâmico foi ultrapassado.

## 5. P1.1 — PIECEWISE em trajetórias: cruzamentos, erro de integração e referência

### 5.1 Onde a curva cruza a troca

- Na rodada 10 a diferença PIECEWISE × LINEAR no caso default (até 1,6e-2 Pa nos monitores) ficou "não isolada".
- Na primeira tentativa desta rodada, o registro de eventos não registrava nada: unidades `newunit=` são negativas e o teste era `>0`. Corrigido para flag lógico.
- **Com o registro correto, no estado inicial default de N51** (`r11/p11/pw_t0_events_PIECEWISE.csv`):
  - o traço do duto na junção está em **Re_g = 2304,1**, a 4,1 da troca de Fanning em 2300;
  - o caminho acústico (Δp = 0,0128 adimensional, ≈ 1,3 kPa) **cruza Re_g = 2300** em s ≈ 0,69 e também Re_g = 2000;
  - nos primeiros 0,01 s: 1909 + 612 eventos em 5037 avaliações.
- É **troca legítima de ramo** ao longo da onda.
- **Em t = 0**, F₃\* difere 92 Pa entre LINEAR e PIECEWISE: o salto acústico inicial na face é grande (≈ 1,3 kPa) e cruza a troca.
- **A partir do 1º passo aceito**, \|ΔF₃\*\| ≤ 9,6e-3 Pa (mediana 5,9e-3), \|ΔG_g\*\| ≤ 3e-6 e \|ΔG_l\*\| ≤ 2,4e-5 kg/m²s (161 instantes, 0–20 s): a junção relaxa, o salto acústico através da face fica pequeno e o erro O(Δp) na troca torna-se desprezível.
- Isso explica os ≤ 1,6e-2 Pa nas células: é mudança de trajetória pela integração da onda de partida, não descontinuidade numérica.

### 5.2 Referência integral e convergência

- `junction_t1_acoustic_substeps = M`: o caminho p₀ → p₁ dividido em M intervalos iguais de pressão, cada um com o mapa PIECEWISE a partir do estado já alcançado.
- É Euler em du/dp = r/(∇p·r), com localização de evento; M → ∞ é a curva integral do campo acústico.
- Face 53 | 54, F₃\* adimensional (1 unidade ≈ 280 Pa); referência M = 256 (`r11/p11/fs_*`):

| Estado | LINEAR − ref | PIECEWISE M = 1 − ref | M = 16 | M = 64 | razão sucessiva (M ≥ 8) |
|---|---|---|---|---|---|
| (a) default N51, t = 0 (cruza Re_g = 2300) | **+0,237 (≈ 66 Pa)** | **−0,092 (≈ 26 Pa)** | +0,017 (4,8 Pa) | +0,004 (1,1 Pa) | 1,9–3,0 (1ª ordem) |
| (b) fixture H4 de 53,98 s (sem cruzamento no estado) | −1,8e-3 (0,50 Pa) | igual ao LINEAR | −1,0e-4 | −2,1e-5 | 2,0 |

**Leitura:**
1. Longe de troca, a linearização única tem erro O(Δp²): 0,5 Pa.
2. **Numa troca C⁰, o erro da linearização única é O(Δp).** LINEAR erra 66 Pa, e com salto descontínuo em U (rodada 9). PIECEWISE (M = 1) é contínuo, mas erra 26 Pa, do lado oposto.
3. A diferença LINEAR × PIECEWISE (92 Pa) é **erro de integração**, não física: ambas convergem para a mesma curva integral quando M cresce.
4. A quadratura por trechos com M sub-passos converge em 1ª ordem. M = 16 já dá ≤ 5 Pa.
5. O Jacobiano implícito diferencia o mesmo mapa (`t1s_side` → `t1s_curvep`), contínuo por trechos.

**Gate P1.1: PASS** (continuidade e equivalência demonstradas; erro quantificado). Recomendação de qualificação para campanhas: PIECEWISE com M ≥ 16. O custo não foi medido em campanha: NOT_VERIFIED.

## 6. P1.3 — Campanhas e refinamento espaço–tempo

**Configuração comum:**
- estado estacionário **discreto** de cada malha mais a mesma semente física de 250 Pa (w = 2 m);
- a semente é equivalente entre malhas: variação de inventário de gás 8,1862e-4 em N401 e 8,1860e-4 em N201;
- N401 foi construído nesta rodada a partir do estacionário de Newton da rodada 8;
- `ASSEMBLED` + CS + PIECEWISE (M = 1), DIRECT, `tol_res = 1e-10`;
- binário `prims_f_r11_campaign`;
- eventos de `plot_temporal_pyvista.py`; intervalos de `interval_metrics.py` (`RES/r11/viz`).

### 6.1 Resultados

| Caso | SEAL (ref.) | PEN | BLOW | SEAL2 (ref.) | T SEAL→SEAL (s) | Δp base (kPa) | Término |
|---|---|---|---|---|---|---|---|
| N51, Δt 0,125 | 28,705 | 35,50 | 57,04 | 64,084 | 35,36 | 39,03 | 64,494 s: 1071, célula 93 |
| N101, Δt 0,125 | 28,337 | 36,23 | 58,06 | 64,647 | 36,26 | 40,42 | 65,012 s: 1071, célula 184 |
| N201, Δt 0,125 | 28,162 | 36,23 | 58,65 | 64,981 | 36,85 | 41,20 | **65,317 s**: 1071, célula 365 |
| N401, Δt 0,125 | 28,088 | em execução no fechamento desta rodada | — | — | — | — | — |
| N101, Δt 0,5 | **63,30** | — | — | — | — | — | 64,359 s: 1071, célula 189 |
| N101, Δt 0,25 | 29,050 | 35,67 | 57,47 | 64,212 | 35,05 | 38,56 | 64,743 s: 1071, célula 184 |
| N101, Δt 0,0625 | 28,035 | 36,18 | 58,43 | 64,879 | 36,86 | 41,32 | 65,172 s: 1071, célula 185 |

**Gate dinâmico do P0.4:**
- N201 passa os 35,41 s do 2070 e completa SEAL → PEN → BLOW → SEAL2.
- Para, como N51 e N101, na **recusa física** da contracorrente inclinada logo após o 2º SEAL.
- Custo do N201: 1572 passos aceitos, 311 rejeitados (patamar H7, §7.1), 3130 s de parede.
- `ASSEMBLED` não altera trajetórias que o legado já resolvia: N101 Δt 0,125 × rodada 10 dá \|Δp\| ≤ 3,3e-7 Pa nos 240 instantes comuns; N51 termina em 64,494 s contra 64,493 s.

**Conservação:** fecho de massa de fase (inventário × fluxos integrados de entrada e saída) ≤ 7,2e-15 relativo no líquido e ≤ 2,1e-15 no gás, ao longo de 64–65 s, em N51, N101, N201 e N101 Δt 0,0625.

### 6.2 Convergência

| Grandeza | Malha (Δt 0,125): diferenças sucessivas, razão | Δt (N101): diferenças, razão |
|---|---|---|
| 1º SEAL | 0,368 / 0,175 / 0,073 s; razões 2,10 e 2,39 (p = 1,07; 1,26) | 0,713 / 0,302 s; razão 2,36 (p = 1,24) |
| PEN | 0,73 / 0,003 s | não monotônico (35,67 / 36,23 / 36,18): evento por passo aceito |
| BLOW | 1,02 / 0,59 s; razão 1,7 | 0,59 / 0,37 s; razão 1,6 |
| SEAL2 | 0,563 / 0,334 s; razão 1,7 | 0,435 / 0,232 s; razão 1,9 |
| T do intervalo | 0,90 / 0,59 s; razão 1,5 | 1,21 / 0,60 s; razão 2,0 |
| Δp na base | 1,39 / 0,79 kPa; razão 1,8 | 1,86 / 0,91 kPa; razão 2,0 |

**Leitura:**
1. **Δt = 0,5 s está fora do regime assintótico.** O 1º SEAL salta um ciclo (63,3 s): o amortecimento numérico do Euler implícito suprime o modo instável semeado. Fica excluído.
2. **1º SEAL:** ordens observadas 1,07 → 1,26 em malha e 1,24 em Δt, coerentes com o esquema de 1ª ordem, mas **a ordem em malha ainda não é constante**. Richardson é apenas **indicativo**:
   - h → 0 em Δt = 0,125: 28,03 s;
   - Δt → 0 em N101: 27,81 s;
   - combinado ≈ **27,5 s**, com faixa de ±0,3 s pelas ordens 1,0–1,3;
   - compatível com a rodada 8 (27,4 ± 0,3 s).
3. **BLOW, SEAL2, T e Δp ainda variam 1–2 % por refinamento**, com razões 1,5–2,0: convergentes, mas sem regime assintótico demonstrado. Não se declara limite.
4. **Nenhuma malha passa do 1º intervalo:** todas param na recusa da contracorrente inclinada entre 64,36 e 65,32 s. O intervalo é **transiente de partida, não ciclo-limite** (§7.3).
5. **Precisão H7:**
   - as rejeições no N201 vêm do patamar (§7.1) e afetam custo, não a solução aceita (‖R‖ ≤ `tol_res`);
   - a detecção de PEN/BLOW por passo aceito limita a resolução desses eventos a ~Δt;
   - os SEALs são refinados por extrapolação de G_g\*.

**Gate P1.3: PARCIAL.**
- 1º SEAL convergente, com estimativa indicativa.
- Eventos seguintes convergentes sem limite assintótico.
- N401 em curso (1º SEAL obtido).
- Ciclo-limite impossível sem P2.

## 7. P0.5, P1.2, P2

### 7.1 P0.5 — Reformulação H7 (δp, δρ_l): **NOT_VERIFIED (não integrada)**

**Mecanismo do patamar, quantificado:**
- Na célula quase líquida, o estado armazenado é U₁ ≈ 1,00009, com quantum ε·U₁.
- A pressão recuperada tem o quantum nC_l²·ε·U₁/(1 − α), com nC_l² = C_l²ω_ρ/ω_P = 1498²·997,05/101325 = 22 082: 4,9e-12 adimensional (5e-7 Pa).
- No fluxo de momento ele aparece multiplicado por π_P = ω_P/(ω_ρω_u²) = 361,8, e no resíduo por Δt/Δs.
- Em N201, Δt = 0,0125 s (Δt/Δs adimensional = 0,023): ≈ 4e-11 por quantum. É o patamar observado (‖R‖ = 1,0–1,6e-10) e a razão do Δt preso em 1–2e-2 s.

**O que a remoção exige:**
- Que a incógnita seja δρ_l = ρ_l − ρ_l,ref (ou p) **armazenada**, e que todo `point_state`, fluxo, matriz de Roe e face T1 recuperem p sem reconstruir U₁ em dupla precisão, como pedido.
- Isso troca a interface de estado de todos os módulos (o protótipo da rodada 7 reduz o patamar ≈ 3500×).
- Não foi feito nesta rodada.

**Consequência com `ASSEMBLED`:** o patamar deixou de ser bloqueio e passou a ser custo. O Newton converge no resíduo verdadeiro com `tol_res = 1e-10`, à custa de Δt menor e rejeições (§6).

### 7.2 P1.2 — MUSCL implícito: **NOT_VERIFIED (não integrado)**

- O protótipo isolado da rodada 9 (ordem 2,03–2,07, conservação, repouso hidrostático exato) não foi integrado.
- O teste de equilíbrio com vazão não nula não foi feito.
- O caminho implícito continua recusando `use_muscl`; Roe de 1ª ordem continua sendo o padrão; SS1 sem MUSCL.

### 7.3 P2 — Contracorrente inclinada e ciclos

Recusa Chexal mantida: N51 64,49 s; N101 64,36–65,17 s em todos os Δt (1071 nas células 184–189, catenária a ≈ 72° da horizontal).

Pesquisa de dados primários:

| Fonte | Medidas | Por que não serve |
|---|---|---|
| Ghiaasiaan et al. (1995) | ar–água, **D = 19 mm**, L = 2,08 m, 0–60° da vertical (cobre os ≈ 17° do riser): fração de vazio média e mapas de regime em contracorrente | diâmetro 2,8× menor; a escala com D da fração de vazio em contracorrente não está estabelecida |
| Estudos de *flooding* ar–água com D = 50–51 mm (OSTI 5116550; tese UGM; Deendarlianto) | só limites de CCFL | sem fração de vazio nem parâmetros de drift-flux |

- Nenhuma fonte com D ≈ 52,5 mm dá C₀/V_gj (ou fração de vazio) em contracorrente nos ângulos da catenária.
- Nenhum fechamento foi derivado. **BLOCKED.**
- **Ciclos × Baliño et al. (2010), T_exp = 85,6 s e Δp_exp = 0,51 bar na base do riser:** só existe o intervalo de partida (§6), que termina na recusa. Não é ciclo-limite e não é comparado: **NOT_VERIFIED.**

## 8. Visualização

`plot_temporal_pyvista.py` (cópias em `evidence/r11/viz`):

| Conjunto | Conteúdo |
|---|---|
| `space2/` | séries por malha (N51/N101/N201, Δt 0,125; N401 parcial): p_in, p na base, G_g\*, G_l\*, α_out, M_g, M_l, configuração H4/H7; eventos SEAL/PEN/BLOW na resolução do passo aceito; mapas espaço–tempo p(s,t) e α_g(s,t) (PyVista e Matplotlib) |
| `time2/` | série em Δt (N101: 0,5/0,25/0,125/0,0625) |
| `anim/` | N201 na geometria 3-D oleoduto–riser colorida por α_g: GIF, MP4 e 11 quadros-chave, inclusive os eventos e o **último instante aceito, 65,32 s** |

Todas as figuras declaram:
- unidades e proveniência;
- o término e o último instante válido de cada corrida (nada é extrapolado após a falha);
- no 3-D, que o modelo é 1-D desenhado sobre a linha de centro (raio exagerado, escala vertical ×2, cor constante por célula, sem campo 3-D inventado).

## 9. Regressões

`RES/r11/env_final/summary.txt`; binário final `6feee26c…` (`prims_f_r11_final`).

| Verificação | Resultado |
|---|---|
| Builds release / `check_all` | OK (`6feee26c…` / `264af3c9…`) |
| `make test` | **31/31** |
| Python | **123 OK** |
| Testes de derivação de decks ([test_make_deck.py](../validation/diagnostics/ss1_mesh_20261123/test_make_deck.py)) | **6/6** (inclui o solver lendo um deck re-derivado e a recusa de diretório) |
| CLI | **8/8** |
| Default × `cf746ef` (SS1 N51, Δt 0,125, 0–20 s) | **byte-idêntico**: `monitor`, `conservation`, `fields`, `boundary_conditions`, `junction_transmission`, `momentum_ledger`, `checkpoint`, `rejected_proposals`, `steps` 1–12, contrato |
| `newton_jacobian='ASSEMBLED'` (mesmo caso) | monitor **idêntico** ao default: em 0–20 s o Newton nunca chega à escalada |
| `chexal_derivative='COMPLEX_STEP'` | arredondamento (≤ 7,6e-10 Pa); **bit a bit igual** à rodada 10 |
| `junction_t1_acoustic_curve='PIECEWISE'` | ≤ 1,6e-2 Pa (§5.1); **bit a bit igual** à rodada 10 |

**Binários:**
- As campanhas usaram `prims_f_r11_campaign` = `prims_f_r11b` (`6c54dd50…`: `ASSEMBLED` + CS + PIECEWISE).
- O final acrescenta os diagnósticos de escrita, a guarda 0 < α < 1 do passo complexo e os sub-passos (default 1).
- Nos casos de regressão, o final reproduz bit a bit as opções da rodada 10.
- A guarda de α só altera um caso em que α seja exatamente 0 ou 1 com CS. Isso não foi observado nas campanhas, e não foi verificado de forma exaustiva.

## 10. Matriz de status

| Item | Status | Evidência |
|---|---|---|
| P0.1 43 decks classificados, conclusões corrigidas/retiradas | **PASS** | §1: 34 VALID, 9 INVALID → REPRODUCED |
| P0.1 teste de derivação, manifesto do lido, proteção de diretório | **PASS** | §1.3; 6/6 |
| P0.2 passo complexo por ramo; pontos não suaves | **PASS** | §2: ≤ 6e-14 em 100 estados; quinas recusadas; α = 0/1 declinados (correção) |
| P0.3 \|A\| = R\|Λ\|R⁻¹, hiperbolicidade, quase monofásico | **PASS** | §3: 700 faces, erro ≤ cond(R)·ε |
| P0.3 propriedade secante | **NOT_VERIFIED** (por desenho: quadratura, não exata) | §3 |
| P0.4 Jacobiano global consistente e validado | **PASS** | §4.2: 1203/1206 colunas, mediana 8,4e-10, banda exata |
| P0.4 bloqueio dinâmico superado | **PASS** | §4.3, §6: N201 de 35,41 a 65,32 s |
| P0.5 reformulação H7 δp/δρ | **NOT_VERIFIED** (não integrada) | §7.1: mecanismo quantificado; com `ASSEMBLED` o patamar é custo |
| P1.1 PIECEWISE: cruzamentos, erro, referência integral | **PASS** | §5 |
| P1.1 custo de PIECEWISE com M ≥ 16 em campanha | **NOT_VERIFIED** | — |
| P1.2 MUSCL implícito integrado | **NOT_VERIFIED** (não integrado) | §7.2 |
| P1.3 1º SEAL em h e Δt | **PASS (indicativo)** | §6.2: ≈ 27,5 ± 0,3 s |
| P1.3 PEN/BLOW/SEAL2/T/Δp convergidos | **PARCIAL** | §6.2: variação de 1–2 % por nível, sem regime assintótico |
| P1.3 N401 | **EM CURSO** | 1º SEAL 28,088 s |
| P2 fechamento de contracorrente inclinada | **BLOCKED** | §7.3 |
| P2 ciclos × Baliño (2010) | **NOT_VERIFIED** | só o intervalo de partida |
| Conservação de massa de fase nas campanhas | **PASS** | §6.1: ≤ 7e-15 |
| Visualização | **PASS** | §8 |
| Regressões | **PASS** | §9 |

## 11. Comandos, binários, evidência e commits

**Binários (`RES/bin`):**

| Binário | sha256 | Uso |
|---|---|---|
| `prims_f_r11b` = `prims_f_r11_campaign` | `6c54dd50…` | `ASSEMBLED`; todas as campanhas da rodada |
| `prims_f_r11c` | `b8105820…` | parse-only/recusa (auditoria dos decks) |
| `prims_f_r11h` | `bab6fc9a…` | sub-passos PIECEWISE (§5.2) |
| `prims_f_r11i` | `475e1ae8…` | §2 |
| `prims_f_r11j` = final | `6feee26c…` | §3 |

**Comandos** (`D = validation/diagnostics/ss1_mesh_20261123`):

```bash
python3 $D/deck_audit.py $RES/bin/prims_f_r11c $RES/r11/p01/deck_audit $RES validation          # §1
PRIMS_BIN=bin/prims_f python3 -m unittest $D/test_make_deck.py                                     # §1.3
gfortran -O2 -Itmp/release $D/chexal_cs_branch_test.f90 $(ls tmp/release/*.o | grep -v main.o) -llapack -lblas -o cstest
python3 $D/chexal_cs_branch_test.py ./cstest cs_branch.json                                        # §2
PRIMS_ROE_AUDIT_OUT=roe.csv prims_f deck.nml; python3 $D/roe_audit.py roe.csv roe.json             # §3
PRIMS_JACOBIAN_CHECK_REL2=1e-3 PRIMS_JACOBIAN_CHECK_OUT=jc.csv PRIMS_NEWTON_PROBE_OLD=U_35412.txt \
  PRIMS_NEWTON_PROBE_DT=4.0E-04 prims_f jc.nml                                                      # §4.2
PRIMS_PIECEWISE_EVENTS_ALL=1 PRIMS_PIECEWISE_EVENTS_OUT=ev.csv prims_f deck.nml                    # §5.1
PRIMS_FACE_SCAN_OUT=fs.csv prims_f deck_with_junction_t1_acoustic_substeps_M.nml                   # §5.2
BIN=$RES/bin/prims_f_r11_campaign $D/run_case.sh ASM_N<N>_dt<dt> 43200 nodes=N n_riser=N \
  initial_u_file="'$RES/ic/U_N<N>_dp250.txt'" time_dim=130.0 field_interval_s=0.5 dt_max_s=<dt> \
  "chexal_derivative='COMPLEX_STEP'" "junction_t1_acoustic_curve='PIECEWISE'" "newton_jacobian='ASSEMBLED'"   # §6
python3 validation/diagnostics/p0p1c_20261119/make_perturbed_ic.py $RES/runs/SSX_N401 250 2.0 343.0 U_N401_dp250.txt U_N401_dp250.json
```

**Commits** (locais; sem push, MR ou merge; `main` = `f3717dd`):
- `92802b8`: código e ferramentas;
- `c6637b5`: relatório, handoff, nota na rodada 10 e evidência `evidence/r11` (4,9 MB);
- commit seguinte: estes hashes.

A campanha N401 continua em execução fora do commit (`RES/runs/ASM_N401_dt0.125`).

## 12. Referências

- Baliño, J. L.; Burr, K. P.; Nemoto, R. H. (2010). *Modeling and simulation of severe slugging in air–water pipeline–riser systems*. Int. J. Multiphase Flow 36, 643–660. Referência SS1: T_exp = 85,6 s, Δp_exp = 0,51 bar.
- Chexal, B. et al. (1992). *Void Fraction Technology for Design and Analysis*. EPRI TR-106326. Equações 3-2…3-34.
- Ghiaasiaan, S. M.; Taylor, K. E.; Kamboj, B. K.; Abdel-Khalik, S. I. (1995). *Countercurrent two-phase flow regimes and void fraction in vertical and inclined channels*. Nucl. Sci. Eng. 119, 182–194 ([OSTI](https://www.osti.gov/biblio/46152-countercurrent-two-phase-flow-regimes-void-fraction-vertical-inclined-channels)).
- Lillibridge, Ghiaasiaan, Abdel-Khalik (1994). *An experimental study of gravity-driven countercurrent two-phase flow in horizontal and inclined channels*. Nucl. Technol. ([OSTI](https://www.osti.gov/biblio/5314859)).
- Estudo de *flooding* ar–água com D = 51 mm, vertical-para-inclinado ([OSTI 5116550](https://www.osti.gov/biblio/5116550)); tese UGM com CCFL em D = 50 mm ([UGM](https://etd.repository.ugm.ac.id/home/detail_pencarian_downloadfiles/1806025)); Deendarlianto et al. ([2010](https://pse.ugm.ac.id/wp-content/uploads/sites/36/Deendarlianto_2010.pdf)).
- Squire, W.; Trapp, G. (1998). *Using complex variables to estimate derivatives of real functions*. SIAM Rev. 40, 110–112. Martins, J. R. R. A.; Sturdza, P.; Alonso, J. J. (2003). *The complex-step derivative approximation*. ACM TOMS 29, 245–262.
- Audusse, E. et al. (2004). *A fast and stable well-balanced scheme with hydrostatic reconstruction for shallow water flows*. SIAM J. Sci. Comput. 25, 2050–2065.
