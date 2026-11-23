# PRIMS-F — Rodada 10: derivada Chexal centralizada (passo complexo), Roe, transição de Fanning e SS1

Rodada de 23/11/2026, máquina `BRJGSD461043` (WSL `weg-linux`).
- Branch `implementation/ss1-mesh-muscl-countercurrent-20261123`, worktree
  `~/Documentos/PRIMS-F-ss1-mesh-20261123`, HEAD inicial `34d9056`.
- Sem push, MR ou merge; `main` (`f3717dd`) e PR #5 intocados.
- Evidência bruta em `RES/r10` (`RES = ~/Documentos/PRIMS-F-ss1-mesh-results-20261123`); cópias leves em
  [validation/diagnostics/ss1_mesh_20261123/evidence/r10/](../validation/diagnostics/ss1_mesh_20261123/evidence/r10/).

**Não mudou:**
- EOS, propriedades, geometria e contornos;
- as **equações** dos fechamentos (Chexal–Lellouche, estratificado e lei de Fanning);
- critérios de recusa, `tol_res = 1e-10`, tolerâncias da face;
- comportamento padrão (byte-idêntico ao `cf746ef`, §8; Fortran 31/31, Python 123, CLI 8/8).

**Opções novas (opt-in):**
1. `chexal_derivative = 'FD' | 'COMPLEX_STEP'`: derivadas do resíduo Chexal por **passo complexo**,
   centralizadas em `chexal_derivatives_si`, o ponto único usado por células, matriz/caminho de Roe,
   Jacobianos e curvas da junção.
2. `junction_t1_acoustic_curve = 'LINEAR' | 'PIECEWISE'`: curva acústica T1 do lado do duto **por trechos**,
   com localização do evento de troca de regime do fechamento estratificado.

## Resumo executivo

1. **9323 eliminado pela derivada exata, não por piso.**
   - O status vinha do teste de consistência por diferenças do Chexal em α → 0, no caminho de Roe.
   - No checkpoint real de 32,72 s, a face 204 falha com FD (1323) e passa com CS (0/401).
   - N201 passa 32,72 s; até ali, a trajetória coincide com a da rodada 9 a 2e-8 Pa.
2. **Com CS, o α\* é redundante:** α\* ≤ 1e-10 é bit a bit igual ao DIRECT. Recomendação: CS + DIRECT.
3. **Fanning em Re = 2300 é contínua com quina.** O salto de 5,5 Pa era da curva acústica linearizada.
   - A curva por trechos (PIECEWISE) o elimina (1,965e-2 → 3,4e-9).
   - N51 passa 53,98 s e completa o primeiro intervalo SEAL → PEN → BLOW → SEAL (T = 35,4 s,
     Δp_base = 39,0 kPa).
4. **Novos términos, nenhum mascarado:**
   - N51 (64,49 s) e N101 (65,01 s): recusa Chexal da contracorrente inclinada (P2, BLOCKED).
   - N201 (35,4 s): o patamar de resíduo ≈ `tol_res` força o Jacobiano completo por diferenças, que não
     deriva em U₂ = 1,8e-22 sob a ponte líquida (face 204, 2070).
5. **Não integrados nesta rodada:** H7 (δp, δρ) e MUSCL implícito (NOT_VERIFIED).
6. **Correção de ferramenta:**
   - `make_deck.py` editava o comentário de proveniência em decks re-derivados.
   - A afirmação da rodada 9 de que o 9323 "não se reproduz no estado congelado" é retirada (§11).
   - Um diretório de campanha sobrescrito foi regenerado.

## 1. P0.1 — O tratamento α* (`junction_seal_alpha0='ASYMPTOTIC'`)

**Opção da rodada 9:**
- avalia o campo cinemático T1 em z_e = max(z, √α*) quando z² < α*;
- a derivada dw = 2z·(…) segue o z real;
- logo, o tratamento é um **campo congelado** abaixo de α*, não o limite α → 0 da função.

**Fixtures congeladas** (`cs_fixture_tests.sh`, binário `prims_f_r10a`, `RES/r10/p02`):
- as três falhas reais da rodada 8/9: P250_N201 (9323), P250_N101_dt0.25 (1625/1627) e P250_N51 (H4);
- pares da face e passo rejeitado de cada uma.

| Fixture | Modo | Falhas internas g(z = 0) | Newton do passo rejeitado | max \|ΔF\|/\|F\| vs CS+DIRECT |
|---|---|---|---|---|
| P250_N201 | FD + DIRECT | **2/4** (1625) | 2ª iteração **3625** (aborta) | 4,2e-13 |
| | CS + DIRECT | 0/4 | ‖R‖ = 6,5e-8 → **1,8e-16** (1 iteração) | 0 |
| | FD + ASYMPTOTIC 1e-10 | 0/4 | idem CS | 0 |
| | CS + ASYMPTOTIC 1e-8 | 0/4 | idem | 5,2e-13 |
| | CS + ASYMPTOTIC 1e-10/1e-12/1e-14 | 0/4 | idem | **0 (bit a bit)** |
| P250_N101_dt0.25 | FD + DIRECT | 1/6 (1627) | ‖R‖ 1,1–1,9e-10 | 1,6e-12 |
| | CS + DIRECT; CS + ASY 1e-10/1e-12/1e-14 | 0/6 | ‖R‖ 1,1–2,0e-10 (patamar, §3.2) | 0 |
| | CS + ASY 1e-8 | 0/6 | ‖R‖ 0,78–2,1e-10 (trajetória diferente) | 1,6e-12 |
| P250_N51 | todos | 0/6 | alterna A ↔ B (Fanning, §4–5) | ≤ 3,2e-14 |

Leitura:
1. **Com a derivada exata (CS), o α* é redundante.**
   - Em α* ≤ 1e-10 o resultado é bit a bit igual ao DIRECT: o α* nunca é ativado depois que a derivada não
     falha.
   - Em α* = 1e-8 o operador muda por ~1e-12 relativo (o campo é congelado onde z² < 1e-8). Não há ganho.
2. **FD + ASYMPTOTIC** removia as falhas por contornar o ponto α ≈ 0, e não por corrigir a derivada.
   - Ele não cobre o caminho de Roe: o 9323 dinâmico ocorre no `DFduj` da face de Roe, fora da curva T1.
   - Foi exatamente o que falhou na campanha ASY N201 da rodada 9.
3. **Continuidade:** em α* ≤ 1e-10 a diferença de fluxo para o limite (CS + DIRECT) é zero na precisão de
   máquina. Em 1e-8 ela é O(1e-12), coerente com F(α*) − F(0) = O(α*^0,45…0,6 · V_gj · α*)
   (rodada 9, §1.3).

**Gate P0.1:** PASS.
- α* ∈ [1e-14, 1e-10] é contínuo e não altera o operador com CS.
- α* = 1e-8 é aceitável (≤ 1e-12), mas não é recomendado.
- **Recomendação: `chexal_derivative='COMPLEX_STEP'` com `junction_seal_alpha0='DIRECT'`.** O ASYMPTOTIC
  fica disponível como diagnóstico.

## 2. P0.2 — Avaliação Chexal centralizada: derivada por passo complexo

### 2.1 Diagnóstico

- Todas as derivadas do Chexal passam por `chexal_derivatives_si` (`module_closure_law.f90`):
  - `point_state` com Jacobiano (células e traços);
  - `DFduj` nos nós de Gauss do caminho de Roe (`module_matrix_roe.f90`: `status = 100 + code`, e
    `face_pair` soma 1200);
  - autovetores e gradientes das curvas T1 (`t1_eig`).
- O status 53/9323 vem do **teste de consistência por diferenças** dessa rotina (rodada 9, §1.4).
- Logo, a correção centralizada é a derivada exata da mesma função, e não uma aproximação α → 0
  replicada em cada consumidor.

### 2.2 Formulação

- `chexal_residual_cocurrent_cs` (`module_chexal_1992.f90`) é a transcrição **em aritmética complexa** do
  mesmo resíduo f = α(C₀(j_l + j_g) + V_gj) − j_g (Eqs. 3-2…3-34; ramos idênticos), com:
  - x = (α, ρ_l, ρ_g, u_l, u_g) [SI], j_l = (1 − α)u_l, j_g = αu_g;
  - par cocorrente com fluxos-fonte f_l, f_g ≥ 0 e θ ≥ 0 (o ramo do limite α → 0 no riser);
  - todas as decisões de ramo pela parte real (seleção de Reynolds, teto de b₁, L ≤ 1, C₃ ≥ 0,5, forma de
    C₂/C₄, mistura vertical/horizontal fr = (90 − θ_v)/90).
- **Derivada:** ∂f/∂x_k = Im f(x + i h e_k)/h com h = 1e-30 \|x_k\|. É exata até o arredondamento, sem
  cancelamento e sem teste de passo.
- **Salvaguardas** (`chexal_derivatives_si`):
  1. a parte real de f(x) deve reproduzir o f₀ da rotina real (≤ 1e-12 relativo), senão usa-se o FD;
  2. **quinas exatas continuam recusadas**: assinaturas de ramo diferentes em x_k(1 ± 1e-10) dão
     CLOSURE_DERIVATIVE, como no FD;
  3. fora do ramo suportado (contracorrente, f_g < 0, ramo HIGH/LOW vertical), o FD original é usado sem
     alteração.
- **Default `FD`:** código idêntico.

### 2.3 Verificação

`chexal_alpha_scan` em 80 estados reais perturbados (1e-12) × α ∈ [1e-18, 1e-1], 5727 avaliações
(`RES/r10/p02`).

| Verificação | FD | COMPLEX_STEP |
|---|---|---|
| Falhas do Jacobiano de `point_state` (status 53) | 27/5727 (α ∈ [1e-17, 1e-12]) | **0/5727** |
| CS × FD onde o FD funciona (α ≥ 1e-6) | — | ≤ 1,9e-9 relativo |
| ∂f/∂α × mpmath 60 dígitos (estado N201) | 1e-12 relativo em α ≥ 1e-3; diferença absoluta ~1e-13 (SI) para α → 0 | 3,7e-14 relativo em 1e-2; diferença absoluta ~1e-13 (SI) para α → 0 |

- Para α → 0, ∂f/∂α → 0 como α^0,45–0,6 e contém o cancelamento C₀j + V_gj − u_g. No estado recuperado com
  a tolerância do fechamento, esse termo vale ~1e-13 (SI) em FD, CS e mpmath.
- Na escala natural (V_gj ≈ 0,34 m/s), a concordância é ≈ 3e-13. O erro relativo maior para α < 1e-12 é
  esse cancelamento, não erro da derivada.

### 2.4 Roe e hiperbolicidade

- A matriz de Roe do PRIMS-F é uma **média de caminho** (`calculate_roe_matrix`: quadratura de Gauss do
  Jacobiano pontual `DFduj` sobre U(t) = U_i + t(U_{i+1} − U_i), com θ interpolado; rodada 18/11).
  Com o passo complexo, cada nó usa a derivada exata da mesma função: a propriedade de média de caminho
  (secante integral) é preservada.
- |A| = R|Λ|R⁻¹ é montado como antes (`dgeev_3x3`, dissipação congelada LAGGED). A hiperbolicidade em
  α → 0 foi verificada na rodada 9 (λ reais até 1e-18).
- Nenhuma aproximação α → 0 é duplicada: o Roe e a junção usam a mesma `chexal_derivatives_si`.

## 3. P0.3 — Status 9323 (N201, 32,72 s)

### 3.1 Fixture

- 9323 = 8000 (face) + 1200 (`face_pair`, caminho de Roe) + 100 + 23.
- O 23 vem de 13 (CLOSURE_DERIVATIVE) somado ao offset do Chexal: o teste FD de `chexal_derivatives_si`
  num nó de Gauss com α ≈ 1e-13…1e-16.
A evidência tem quatro partes.

1. **Fixture direta (checkpoint de 32,72 s da campanha ASY N201 da rodada 9)** (`RES/r10/p03/ASY_N201_9323`):
   - varredura das 401 faces com `PRIMS_FACE_SCAN_OUT`, que inclui a matriz de Roe por caminho;
   - os mesmos estados (checkpoint, U_old, U_trial) com o binário FD da rodada 9 e com o binário CS.

   | Estado | FD (`prims_f_r9_campaign`) | CS (`prims_f_r10_campaign`) |
   |---|---|---|
   | checkpoint 32,72 s | **1 face falha: face 204 (1ª face do riser), status 1323** = 1200 + 100 + 23, o componente de face do 9323 | **0/401** |
   | U_old do passo rejeitado | 0/401 | 0/401 |
   | U_trial | 0/401 | 0/401 |

   **O 9323 se reproduz no estado congelado e é eliminado pela derivada exata.** Isso corrige a rodada 9
   (§11).
2. **Mecanismo (estático):** o `DFduj` de cada nó de Gauss chama `point_state` com Jacobiano. No scan de α,
   essa chamada falha 27/5727 vezes com FD e **0/5727 com CS** (§2.3).
3. **Mesmo mecanismo na face T1 (fixture congelada P250_N201):** é a falha da rodada 8, último passo
   rejeitado, Δt = 1,07e-9 s.
   - Com FD, a face falha em z = 0 (1625) e o Newton aborta em 3625.
   - **Com CS, o mesmo passo converge numa iteração a ‖R‖ = 1,8e-16** (tabela §1), com ou sem PIECEWISE.
4. **Dinâmico:** reexecução N201 (§3.3).
- A correção é a da §2: derivada exata e centralizada. Não há piso, clipping, mudança de tolerância ou
  fallback.

### 3.2 Fixture residual (não resolvida)

**P250_N101_dt0.25:** com CS (± PIECEWISE), a face não falha mais, mas o Newton fica no patamar:
- ‖R‖ oscila entre 7,8e-11 e 2,2e-10;
- F₃* alterna entre dois valores separados por 1,8e-6 (1,6e-9 relativo).

Não é derivada Chexal nem a troca de Fanning (PIECEWISE não muda nada). É um patamar de arredondamento
≈ `tol_res` neste Δt (1,56e-3 s). Status: **NOT_VERIFIED**, sem correção nesta rodada. O efeito dinâmico
aparece nas campanhas (§6).

### 3.3 Reexecução N201

| Caso | Opções | SEAL (ref.) | Término |
|---|---|---|---|
| ASY_P250_N201 (rodada 9) | FD + ASYMPTOTIC | 28,16156 | 32,720 s: PREPARE_DISSIPATION 9323 |
| CSPWA_P250_N201 | CS + PIECEWISE + ASYMPTOTIC | 28,16156 | **35,412 s: ASSEMBLY 2070** (747 aceitos, 148 rejeitados) |
| CSPW_P250_N201 | CS + PIECEWISE (DIRECT) | 28,16156 | **35,362 s: ASSEMBLY 2070** (742 / 146) |

- **32,72 s superado nas duas variantes.** Pré-falha, a trajetória é a mesma da rodada 9:
  - \|Δp\| ≤ 2,2e-8 Pa (entrada e base) nos 229 instantes comuns de monitor;
  - SEAL refinado com diferença de 2e-11 s.
- **Sensibilidade à opção α\*:** DIRECT e ASYMPTOTIC terminam no mesmo modo, a 0,05 s um do outro.
  Isso concorda com a §1: com CS, o α\* não atua.

**Novo término 2070 — mecanismo identificado** (`RES/r10/p03/CSPWA_P250_N201`):
1. **Patamar de resíduo.** Desde ≈ 34 s, quase toda tentativa é rejeitada: o Newton estaciona em
   ‖R‖ = 1,0–1,6e-10, logo acima de `tol_res = 1e-10`. Os passos aceitos ficam em 3–8e-11, e o Δt fica
   preso em 1–2e-2 s (Δt_max 0,125). É o mesmo patamar da fixture P250_N101_dt0.25 (§3.2).
2. **Escalonamento do Jacobiano.** Com o Newton lento (it ≥ 7) ou após falha de globalização, o solver
   troca o Jacobiano de dissipação congelada pelo Jacobiano completo por diferenças (`jac_dissipation_fd`,
   `module_simulate_pipe_riser.f90` l. 2233 e 2352; o resíduo não muda).
3. **Falha do Jacobiano completo na face 204** (células 204 | 205, 1ª face do riser sob a ponte líquida
   H7):
   - U₂ = αρ_g da célula 204 vale **1,8e-22** (as seguintes: 6,9e-21, 1,3e-19, …): o gás decai sob o selo.
   - O passo da diferença em U₂, min(ε_fd·max(\|U₂\|, 1e-5), 0,2·U₂) = 3,7e-23, já nasce abaixo do piso
     `step_min` = 32ε·max(\|U₂\|, 1e-8) = 7,1e-23.
   - `differentiate(1, 2)` falha sem amostrar: face 70, que somado aos 2000 de face dá o 2070.
   - Diagnóstico de escrita: `face_diff_last` e `PRIMS_ASSEMBLY_FAIL_OUT`, registrando
     `2070,204,FACE` e a última chamada (lado 2, componente 1) bem-sucedida.
4. **Prova na fixture** (estado aceito real de 35,412 s, Δt do passo que falhou):

   | Jacobiano | Resultado |
   |---|---|
   | dissipação congelada (`jac_dissipation_fd=.false.`) | Newton converge: ‖R‖ 4,4e-8 → 2,3e-16 |
   | completo por diferenças (`.true.`) | **2070 na face 204 já na iteração 0** |

   O reinício desse estado por 0,5 s reproduz o 2070 após 15 passos aceitos, com resultado bit a bit
   igual entre o binário de campanha e o de diagnóstico.

**Leitura:**
- O piso `step_min` está correto: abaixo dele, a diferença é dominada por arredondamento.
- A derivada ∂F/∂U₂ em U₂ ~ 1e-22 não é obtenível por diferenças. Exige derivada exata da face em relação
  a U₂ (passo complexo ou analítica) no Jacobiano completo.
- É a mesma classe α → 0, agora no Jacobiano da face. Não foi mascarada: nem piso de α, nem fallback para
  o Jacobiano congelado.
- **Gate P0.3:** PASS para o 9323. Novo término identificado, com correção proposta: derivada exata no
  Jacobiano completo da face, e o patamar de resíduo de (1) como problema a montante (P1.1).

## 4. P0.4 — Transição de Fanning em Re = 2300

**Lei implementada** (`mod_void_helpers`):
- Re < 2000: f = 16/Re;
- Re > 2300: `calcular_fatrito` (correlação turbulenta explícita, −4 log₁₀, Fanning);
- 2000 ≤ Re ≤ 2300: interpolação linear entre 16/2000 e f_t(2300).

Limites laterais (`fanning_audit.py`, mpmath 50 dígitos; célula do duto de P250_N51: α = 0,5598,
D_g = 34,73 mm, ε/D_g = 1,32e-3):

| Re | f⁻ | f⁺ | salto de f | f′⁻ | f′⁺ | d ln τ/d ln Re (−/+) |
|---|---|---|---|---|---|---|
| 2000 | 0,008 | 0,008 | 9e-26 | −4,0e-6 | +1,344e-5 | 1,00 / 5,36 |
| 2300 | 0,0120328 | 0,0120328 | 1,2e-25 | +1,344e-5 | **−1,547e-6** | 4,57 / 1,70 |

- **Natureza: contínua, com quina (C⁰, Lipschitz).** Não há descontinuidade constitutiva. A tensão de
  parede τ = fρu\|u\|/2 é contínua; sua derivada salta (a inclinação de f inverte o sinal em 2300).
- O fluxo F(U) (pela recuperação de equilíbrio local estratificado) é contínuo. A = ∂F/∂U salta, e com
  ele o autovetor acústico r₁.
- **Origem do salto de 5,5 Pa em F₃*:** a curva acústica T1 é **linearizada em U_L**
  (U_L* = U_L + (p − p_L) r₁(U_L)/(∇p·r₁)). O campo é tomado do ramo de U_L, mesmo quando o caminho entra
  no outro ramo. É um erro da integração da curva, não da lei.
- **Gate P0.4: PASS.** Transição contínua com quina comprovada; o salto é numérico.

## 5. P0.5 — Curva acústica por trechos (`PIECEWISE`)

### 5.1 Formulação

No lado do duto (fechamento estratificado):
- O caminho linearizado u(s) = u₀ + s(p₁ − p₀)k₀, s ∈ [0, 1], é testado contra os indicadores de regime
  **do próprio fechamento**: Re_g − 2000, Re_g − 2300, Re_l − 2000, Re_l − 2200, Re_l − 2300.
  - Os diâmetros hidráulicos são os de `stratified_derivatives_si`: D_g = αD/(1 − γ + γ_i),
    D_l = (1 − α)D/γ.
  - Os indicadores são calculados com `alpha2gamma` e os primitivos de `point_state`.
- A primeira troca é localizada por bissecção em s (até 4ε).
- O trecho restante usa o campo do lado em que entra, avaliado logo dentro dele
  (s_e + 1e-6(1 − s_e)): u₁ = u(s_e) + (1 − s_e)(p₁ − p₀)k₂.
- Um início exatamente sobre a troca é tratado como evento em s = 0.
- **Sem troca no caminho, o resultado é idêntico ao LINEAR.**
- O Jacobiano implícito diferencia o mesmo mapa (`t1s_side` → `t1s_curvep`), agora contínuo com quina.

### 5.2 Fixture H4 (P250_N51, 53,98 s; 81 estados da rodada 9; `RES/r10/p05`)

| | LINEAR | PIECEWISE |
|---|---|---|
| F₃* ao longo de A → B (40 passos) | um salto de **1,965e-2** (= 5,5 Pa) | maior passo **3,4e-9**; variação total 1,5e-8 (Lipschitz) |
| Dispersão sob perturbações 1e-13…1e-10 de A | 1,965e-2 (duas raízes) | 1,4e-7 |
| Newton do passo rejeitado | alterna A ↔ B sem convergir (‖R‖ ≈ 1,6e-9) | um único F₃*; ‖R‖ estabiliza em 1,087e-10 (≈ `tol_res`, no Δt mínimo dessa fixture) |

**Gate P0.5: PASS na fixture.** O salto artificial foi eliminado sem alterar a lei de atrito.
Comportamento dinâmico: §6.

## 6. Campanhas SS1

**Configuração comum:**
- estado inicial das rodadas 7–9: equilíbrio discreto + semente física de 250 Pa;
- Δt_max = 0,125 s; T1 + LIQUID_BRIDGE + IMPLICIT; Roe LAGGED; `tol_res = 1e-10`;
- binário `prims_f_r10_campaign` (`ede12f0c…`);
- eventos de `plot_temporal_pyvista.py`; intervalos de `interval_metrics.py` (`RES/r10/viz`).

| Caso | Opções | SEAL (ref.) | PEN | BLOW | 2º SEAL (ref.) | Término |
|---|---|---|---|---|---|---|
| CSPW_P250_N51 | CS + PIECEWISE (DIRECT) | 28,705 | 35,488 | **57,074** | **64,083** | **64,493 s: 1071 CHEXAL_DOMAIN**, célula estendida 93 |
| ASY_P250_N51 (rodada 9) | FD + ASYMPTOTIC | 28,705 | 35,497 | — | — | 53,977 s: Newton (salto H4) |
| ASY_P250_N101 (rodada 9) | FD + ASYMPTOTIC | 28,337 | 36,173 | 58,103 | 64,649 | 65,013 s: 1071 CHEXAL_DOMAIN, célula 184 |
| CSPWA_P250_N101 | CS + PIECEWISE + ASY | 28,337 | 36,261 | 58,050 | 64,648 | 65,013 s: 1071 CHEXAL_DOMAIN, célula 184 (= rodada 9) |
| ASY_P250_N201 (rodada 9) | FD + ASYMPTOTIC | 28,162 | — | — | — | 32,720 s: 9323 |
| CSPWA_P250_N201 | CS + PIECEWISE + ASY | 28,162 | — | — | — | 35,412 s: ASSEMBLY 2070, face 204 (§3.3) |
| CSPW_P250_N201 | CS + PIECEWISE (DIRECT) | 28,162 | — | — | — | 35,362 s: ASSEMBLY 2070, face 204 (§3.3) |

**1º SEAL por malha** (refinado; as três com Δt_max = 0,125 s):
- valores 28,705 / 28,337 / 28,162 s para N = 51 / 101 / 201;
- diferenças sucessivas 0,368 e 0,175 s, razão 2,1: ordem observada ≈ 1,07, coerente com o esquema de
  1ª ordem;
- só com três malhas e sem N401, **não há estimativa de convergência declarada**.
- PEN e eventos seguintes existem só em N51/N101: N201 para antes da PEN.

### 6.1 N51: o salto H4 foi superado

- O passo de 53,977 s (rodada 9: Newton alternando entre as duas raízes de F₃*) foi aceito.
- Até ali, a trajetória coincide com a da rodada 9: SEAL refinado 28,70493244314 s em ambas (diferença
  3e-11 s); PEN 35,488 × 35,497 s.
- A corrida segue o primeiro intervalo completo: PEN → BLOW (57,07 s) → 2º SEAL (64,08 s).

### 6.2 Novo término (N51, 64,493 s): recusa constitutiva, não falha numérica

- **Sequência:**
  1. o Newton propõe estados com `proposal_status = 1071` (CHEXAL_DOMAIN) na célula estendida 93;
  2. após 18 retrocessos, NEWTON_GLOBALIZATION_FAILURE (6000), com Δt reduzido a 3,3e-8 s;
  3. os passos aceitos imediatamente antes têm ‖R‖ ≈ 1e-16.
- **Estado no último instante aceito:**
  - s ≈ 67,1 m, θ = 1,27 rad (72,7° da horizontal; θ_v ≈ 17°), no trecho **inclinado** da catenária;
  - célula física 91 = estendida 93 (2 células fictícias);
  - u_l tem mínimo local de 6,3e-9 m/s (vizinhas: 3,4e-4 e 1,5e-5 m/s): a reversão do líquido é iminente;
  - u_g ≈ 1,03 m/s (sobe).
- As propostas do Newton nessa célula caem fora do domínio Chexal (1071). É o início da
  **contracorrente inclinada**, que o Chexal implementado recusa por desenho (rodadas 6–9).
- É o mesmo modo de N101 na rodada 9 (65,013 s, célula 184): o instante é consistente entre malhas
  (64,49 × 65,01 s).
- Não foi mascarado; a extensão constitutiva é o P2 (§7.3, BLOCKED).

### 6.2b N101: as opções não alteram a física onde não atuam

CSPWA N101 × ASY N101 (rodada 9):
- \|Δp\| ≤ 3,7e-7 Pa (entrada e base) nos 240 instantes de monitor comuns;
- SEAL refinado com diferença de 6e-11 s; 2º SEAL refinado 64,648 × 64,649 s;
- PEN 36,26 × 36,17 s e BLOW 58,05 × 58,10 s: eventos de passo, cuja resolução é limitada pelo Δt
  aceito;
- mesmo término (1071, célula 184, 65,013 s).

### 6.3 Primeiro intervalo SEAL → SEAL (partida, **não** ciclo-limite)

| Caso | T (s) | Δp na base do riser (kPa) | Δp na entrada (kPa) |
|---|---|---|---|
| CSPW N51 | 35,39 | 39,02 | 38,80 |
| CSPWA N101 | 36,24 | 40,42 | 40,18 |
| ASY N101 (rodada 9) | 36,30 | 40,42 | 40,18 |
| Baliño et al. (2010), SS1 experimental | 85,6 | 51 | — |

- O intervalo de partida tem T ≈ 0,42 T_exp e Δp ≈ 0,77 Δp_exp.
- Não é comparável a um ciclo-limite: só há um intervalo (N51, N101), e ele termina na recusa da
  contracorrente inclinada, que ocorre logo após o 2º SEAL.
- A convergência em malha do intervalo não pode ser declarada: N201 não chega à PEN.
- O ciclo seguinte, que é onde se forma o ciclo-limite, exige a extensão P2.

## 7. P1.1, P1.2, P2

### 7.1 P1.1 — Estados perturbados (δp, δρ) no H7: **NOT_VERIFIED (não integrado)**

- **O que existe:** o protótipo da rodada 7 (`h7_floor_prototype.py`) reduz o patamar de resíduo do H7 em
  ~3500× com incógnitas ρ − ρ_ref ou p.
- **O que não foi feito:** integrar o protótipo ao solver da face exige trocar as incógnitas e o
  escalonamento do 2×2 interno de `t1s_solve2` e do Jacobiano implícito. Isso mexe no núcleo de todas as
  faces H7.
- **Motivos para não integrar nesta rodada:**
  - As falhas dinâmicas que motivavam o P1.1 (1625/1627/3625/9323) foram eliminadas pela derivada exata
    (§1–3), sem mudar incógnitas.
  - O patamar remanescente (§3.2, P250_N101_dt0.25: ‖R‖ ≈ 1–2e-10) é o único caso aberto em que o
    protótipo pode ajudar.
  - A integração fica como próximo passo, com essa fixture como teste de aceitação.

### 7.2 P1.2 — MUSCL implícito: **NOT_VERIFIED (não integrado); SS1 não ativado**

- O protótipo da rodada 9 (ordem 2,03–2,07; reconstrução hidrostática exata no repouso) não foi
  portado para o caminho implícito.
- O PRIMS-F continua recusando `use_muscl` no caminho implícito: `module_simulate_pipe_riser.f90`,
  "FV1 verified path requires use_muscl=.false."; status 1, inalterado.
- Pela regra da rodada, o MUSCL não foi ativado no SS1. Os gates da junção agora passam nas fixtures e
  (ver §6) nas campanhas; a integração é a próxima frente.

### 7.3 P2 — Contracorrente inclinada e comparação com Baliño (2010)

- **Contracorrente inclinada: BLOCKED.**
  - A recusa Chexal (`CHEXAL_DOMAIN` 1071) foi mantida.
  - Não há dado primário de C₀/V_gj/CCFL inclinado ar–água com D ≈ 50 mm.
  - Nenhum fechamento opt-in foi criado, porque não há dados que o sustentem.
- **Ciclos × experimento (T_exp = 85,6 s; Δp_exp = 0,51 bar na base do riser): NOT_VERIFIED.**
  - Só o intervalo de partida existe (§6.3: T ≈ 35–36 s, Δp ≈ 39–40 kPa).
  - N51 e N101 param na contracorrente inclinada logo após o 2º SEAL; N201 para antes, em 35,4 s (§3.3).
  - Sem ciclo-limite, não há comparação válida com T_exp e Δp_exp.

### 7.4 Visualização

`plot_temporal_pyvista.py` (`RES/r10/viz/campaigns`, `RES/r10/viz/n51`, `RES/r10/viz/n101`):
- **Séries:** pressões (entrada e base), G_g\*, G_l\*, α_out, M_g, M_l, configuração H4/H7 e eventos para
  CSPW N51, CSPWA N101, CSPW N201 e ASY N201 (rodada 9).
- **Mapas espaço–tempo p(s,t) e α_g(s,t):** dos snapshots calculados, para N51 (0–64,49 s), N101
  (0–65,01 s) e N201 (0–35,36 s).
- Eventos em `events.csv` / `events.json`.
- O 3-D, o GIF e o MP4 não foram refeitos (rodada 8).
- As figuras declaram unidades, último instante válido e proveniência; o modelo é 1-D, sem campo 3-D
  inventado.

## 8. Regressões

Execução: `RES/r10/env_final/summary.txt`, com o binário final = `prims_f_r10c`.

| Verificação | Resultado |
|---|---|
| Builds release / `check_all` | OK (`e59d1c37…` / `a399ee55…`). O binário final difere do de campanha (`ede12f0c…`) só pelos diagnósticos de escrita; saídas numéricas bit a bit iguais (§3.3) |
| `make test` | **31/31** |
| Python | **123 OK** |
| CLI | **8/8** |
| Default × `cf746ef` (SS1 N51, Δt 0,125, 0–20 s) | **byte-idêntico**: `monitor`, `conservation`, `fields`, `boundary_conditions`, `junction_transmission`, `momentum_ledger`, `checkpoint`, `rejected_proposals`, `steps` 1–12, contrato (exceto `input_file`) |
| `chexal_derivative='COMPLEX_STEP'` × default (mesmo caso) | difere em arredondamento: \|Δp_in\| ≤ 4,7e-10 Pa, \|Δp_base\| ≤ 7,6e-10 Pa, \|Δṁ_l\| ≤ 9e-14 kg/s; contrato registra a opção |
| `junction_t1_acoustic_curve='PIECEWISE'` × default (mesmo caso) | difere desde t = 0: \|Δp_in\| ≤ 1,6e-2 Pa, \|Δṁ_l,base\| ≤ 1,1e-5 kg/s (≈ 1e-5 relativo), \|Δα_out\| ≤ 1,9e-7 |

> **Rodada 11:** o indicador foi isolado. O traço do duto em t = 0 está em Re_g = 2304,1, e o salto
> acústico inicial (≈ 1,3 kPa) cruza Re_g = 2300 e 2000. A diferença é erro de integração da onda de
> partida (92 Pa em F₃\* só em t = 0; ≤ 1e-2 Pa depois). Ver
> [PRIMSF_R11_PROVENANCE_GLOBAL_JACOBIAN_H7_QUALIFICATION.md](PRIMSF_R11_PROVENANCE_GLOBAL_JACOBIAN_H7_QUALIFICATION.md) §5.

Sobre a diferença do PIECEWISE:
- É compatível com o caminho acústico do duto cruzando um indicador de regime já no estado inicial legado
  (ver §5.1).
- Qual dos cinco indicadores cruza não foi isolado (**NOT_VERIFIED**).
- A magnitude é a do erro de linearização que a opção corrige.

## 9. Matriz de status

| Item | Status | Evidência |
|---|---|---|
| P0.1 α\* ∈ {1e-8 … 1e-14}: continuidade e mudança de operador | **PASS** | §1: α\* ≤ 1e-10 bit a bit = DIRECT com CS; 1e-8 muda ≤ 1,6e-12 |
| P0.1 recomendação | CS + DIRECT | ASYMPTOTIC redundante com CS |
| P0.2 Chexal centralizado (derivada exata, um ponto para células, Roe, Jacobianos, junção) | **PASS** | §2: 0/5727 falhas (FD 27/5727); CS × FD ≤ 1,9e-9; × mpmath ~1e-13 |
| P0.2 verificação numérica explícita de \|A\| = R\|Λ\|R⁻¹ | **NOT_VERIFIED** | Montagem inalterada; hiperbolicidade da rodada 9 |
| P0.3 9323 (N201, 32,72 s) | **PASS** | §3.1: checkpoint real, face 204 1323 com FD → 0/401 com CS; N201 passa 32,72 s nas duas variantes |
| P0.3 novo término N201 (35,4 s, 2070) | **IDENTIFICADO; correção NOT_VERIFIED** | §3.3: patamar de resíduo → Jacobiano completo FD → ∂/∂U₂ impossível em U₂ = 1,8e-22 (face 204) |
| P0.3 patamar ‖R‖ ≈ 1–2e-10 (N101_dt0.25, N201 > 34 s) | **NOT_VERIFIED** | §3.2, §3.3; candidato: P1.1 |
| P0.4 Fanning em Re = 2300 (natureza, limites, derivadas, salto 5,5 Pa) | **PASS** | §4: contínua com quina; salto numérico (curva linearizada) |
| P0.5 curva acústica por trechos (fixture H4) | **PASS** | §5: salto 1,965e-2 → 3,4e-9; uma raiz |
| P0.5 campanha N51 (antes/depois) | **PASS** | §6.1: 53,977 s superado; ciclo de partida completo até 64,08 s |
| P1.1 H7 com estados (δp, δρ) integrado | **NOT_VERIFIED** (não integrado) | §7.1 |
| P1.2 MUSCL implícito integrado | **NOT_VERIFIED** (não integrado); SS1 sem MUSCL | §7.2 |
| P1.3 refinamento em malha (51/101/201) | **PARCIAL** | §6: 1º SEAL nas três; intervalo completo em 51 e 101; N201 para em 35,4 s |
| P1.3 refinamento em Δt (0,5/0,25/0,125/0,0625) com CS + PIECEWISE | **NOT_VERIFIED** | Não executado nesta rodada |
| P2 contracorrente inclinada | **BLOCKED** | Sem dado primário; recusa mantida (N51 64,49 s; N101 65,01 s) |
| P2 ciclos × Baliño (2010) | **NOT_VERIFIED** | Só o intervalo de partida (T 35–36 s, Δp 39–40 kPa × 85,6 s, 51 kPa) |
| Visualização | **PASS** | §7.4 (séries e mapas espaço–tempo) |
| Regressões (31/31, 123, 8/8; default byte-idêntico ao `cf746ef`) | **PASS** | §8 |
| PIECEWISE no caso H4 0–20 s: indicador que cruza | **NOT_VERIFIED** | §8 (≤ 1,6e-2 Pa) |
| Ferramenta `make_deck.py` (decks re-derivados) | **Corrigida**; afirmação da rodada 9 retirada | §11 |

## 10. Commits, binários e comandos

**Binários** (`RES/bin`, gfortran 13.3.0, `make FC=gfortran LIBS='-llapack -lblas'`):

| Binário | sha256 | Uso |
|---|---|---|
| `prims_f_r10a` | `1e69163c…` | só CS (fixtures §1–3) |
| `prims_f_r10b` = `prims_f_r10_campaign` | `ede12f0c…` | CS + PIECEWISE: fixtures §5 e todas as campanhas |
| `prims_f_r10c` | `e59d1c37…` | + diagnósticos de escrita (`face_diff_last`, `PRIMS_ASSEMBLY_FAIL_OUT`); saídas numéricas bit a bit iguais às do r10b no reinício do 2070 |

**Comandos** (`D = validation/diagnostics/ss1_mesh_20261123`):

```bash
bash $D/cs_fixture_tests.sh                    # §1-§3 fixtures (BIN=prims_f_r10a)
python3 $D/fanning_audit.py                    # §4
bash $D/piecewise_fixture_tests.sh             # §5
BIN=$RES/bin/prims_f_r10_campaign $D/run_case.sh CSPW_P250_N51 14400 initial_u_file="'$RES/ic/U_N51_dp250.txt'" \
  time_dim=130.0 field_interval_s=0.5 "chexal_derivative='COMPLEX_STEP'" "junction_t1_acoustic_curve='PIECEWISE'"
BIN=... $D/run_case.sh CSPWA_P250_N{101,201} 43200 nodes=N n_riser=N initial_u_file="'$RES/ic/U_N{N}_dp250.txt'" \
  time_dim=130.0 field_interval_s=0.5 "junction_seal_alpha0='ASYMPTOTIC'" "chexal_derivative='COMPLEX_STEP'" \
  "junction_t1_acoustic_curve='PIECEWISE'"     # CSPW_P250_N201: the same without ASYMPTOTIC
python3 $D/interval_metrics.py OUT.json LABEL=RUN ...
PYTHONPATH=$RES/pylib python3 $D/plot_temporal_pyvista.py OUT --series A=RUN ... --spacetime A=RUN ...
# §3.1: face scan of the real 32.72 s checkpoint (decks via the corrected make_deck.py)
PRIMS_FACE_SCAN_OUT=scan.csv prims_f_r9_campaign|prims_f_r10_campaign scan_{FD,CS}_ckpt.nml
# §3.3: Newton probe and restart of the 35.412 s state
PRIMS_ASSEMBLY_FAIL_OUT=af.csv PRIMS_NEWTON_PROBE_OUT=... PRIMS_NEWTON_PROBE_OLD=U_old.txt PRIMS_NEWTON_PROBE_DT=1.0073330223159141E-09 \
  prims_f_r10c probe_fd{F,T}.nml
```

**Commits** (locais; sem push, MR ou merge):
- `bd23f44`: código (CS, PIECEWISE, diagnósticos), `make_deck.py` e ferramentas da rodada;
- `84f6668`: este relatório, o handoff, a correção na rodada 9 e a evidência `evidence/r10` (7,3 MB);
- commit seguinte: registro destes hashes.

## 11. Correção de ferramenta: `make_deck.py` em decks re-derivados (afeta as rodadas 8–10)

**Defeito:**
- A regex de substituição atuava no texto inteiro, e não só no corpo do namelist.
- Num deck derivado de outro deck derivado, a primeira ocorrência de `out_dir=`, `initial_u_file=` e
  `time_dim=` está no **comentário de proveniência** (`! derived from … with: …`). O novo valor ia para o
  comentário, e o corpo mantinha o valor antigo.
- Chaves ausentes do deck-base eram acrescentadas corretamente: as opções sob teste
  (`chexal_derivative`, `junction_t1_acoustic_curve`, `junction_seal_alpha0`) sempre foram aplicadas.
- **Correção:** linhas de comentário nunca são editadas. Decks de primeira geração (todas as campanhas
  via `run_case.sh`) saem byte-idênticos.

**Auditoria** (`RES`: 43 decks re-derivados):

| Uso | Chave perdida | Efeito |
|---|---|---|
| Sondas `probe_*` (rodadas 9–10: fixtures g(z)/Newton das §1, §5) | só `out_dir` | Nenhum na evidência: as sondas param antes da integração e escrevem CSVs por variável de ambiente. Só `closure_contract`/`run_metadata` de `r8/p02/*/out_probe` foram reescritos. |
| Rodada 9, `r9/p02/*/scan_{DIRECT,ASYMPTOTIC}` | `initial_u_file` | Varreram U_trial em vez de U_old. Os dois estados estão na tabela de U_old/U_trial acima, sem falhas com CS. |
| **Rodada 9, `r9/p02/ASY_N201_prepare/scan_{ckpt,old,trial}`** | `out_dir`, `initial_u_file`, `time_dim` | **Varreram o estado inicial t = 0, não o checkpoint de 32,72 s.** A afirmação da rodada 9 ("não se reproduz no estado congelado") **não foi testada e é retirada**: refeita, a §3.1 mostra que se reproduz (face 204, 1323). Apenas `closure_contract`/`inlet_contract`/`run_metadata` de `runs/ASY_P250_N201` foram reescritos (09:00:41); os dados da campanha são originais (08:58). |
| **Rodada 10, sonda e reinício do 2070** (§3.3) | `out_dir`, `initial_u_file`, `time_dim` | **Sobrescreveram `runs/CSPWA_P250_N201`** a partir de 13:40. Só `run_status.txt` e `GUARD_STATUS.json` são originais; o diretório foi preservado como `CSPWA_P250_N201.overwritten_by_probe_20261123`, com README. A campanha foi **regenerada do zero** (determinística, 1 thread). Ela reproduz o original: `run_status.txt` idêntico exceto CPU/wall (35,41196114120007 s, 747/148 passos, 2070). |
