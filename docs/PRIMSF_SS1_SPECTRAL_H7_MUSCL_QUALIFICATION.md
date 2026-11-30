# PRIMS-F — Rodada 8: estabilidade espectral, falhas H4/H7, inicialização discreta, MUSCL e visualização SS1

Rodada de 23–24/11/2026, máquina `BRJGSD461043` (WSL `weg-linux`).
- Branch `implementation/ss1-mesh-muscl-countercurrent-20261123`, worktree
  `~/Documentos/PRIMS-F-ss1-mesh-20261123`; continuação da rodada 7 (HEAD inicial `12d3801`, base
  experimental `cf746ef`).
- Sem push, MR ou merge. `main` (`f3717dd`) e PR #5 intocados.
- Evidência bruta: `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/` (`RES/`, subpastas `steady/`,
  `r8/`); cópias leves em
  [validation/diagnostics/ss1_mesh_20261123/evidence/r8/](../validation/diagnostics/ss1_mesh_20261123/evidence/r8/).

**Não mudou:**
- EOS, propriedades, geometria, fechamentos (estratificado 1, CHEXAL_1992 5), contornos;
- critérios de admissibilidade e recusa, `tol_res = 1e-10`, tolerância da face 1e-11;
- nenhum clipping, fluxo artificial ou fallback.

**Mudou:** só diagnósticos opt-in.
- Em `scr/main.f90`, ativados por variáveis de ambiente `PRIMS_*`:
  - linearização analítica;
  - Newton estacionário;
  - varredura de faces;
  - sonda de Newton;
  - varredura g(z).
- Em `module_simulate_pipe_riser.f90`: três variáveis de diagnóstico **só escritas**
  (`junction_seal_gscan_on` falso por padrão, `junction_seal_gscan`, `junction_seal_res_fail`).
- Com tudo desligado, o binário é **byte-idêntico** ao `cf746ef` (§9).

## Resumo executivo

| Item | Status | Resultado principal |
|---|---|---|
| P0.1 espectro de alta frequência | **PASS** | σ_max(h) = 0,06881 / 0,06919 / 0,06938 / 0,06948 / 0,06953 s⁻¹ (51→801 nós), **limitado e convergente** (ordem 1, limite ≈ 0,0696). Todas as células estritamente hiperbólicas. Limite de alta frequência dos coeficientes congelados σ_∞ = +0,0020 s⁻¹ (convergido). Sem as fontes: nenhum modo instável. 3 famílias instáveis no limite, rastreadas por forma (MAC ≥ 0,99) |
| P0.2 falhas da junção | **BLOCKED** (reproduzidas, causa identificada) | (2) e (3): a avaliação em z = 0 da curva cinemática falha com CLOSURE_DERIVATIVE (53) quando α_R ≈ 1e-12 a 1e-10, de forma intermitente; a seleção H4/H7 depende de g(z_c) e alterna. (1): mal-condicionamento do subproblema interno 2×2 (g(z_c) varia 9 % entre estados a 1e-9); mecanismo exato NOT_VERIFIED. Nenhuma correção sem violar as restrições |
| P0.3 reformulação H7 (δρ, δp) | **BLOCKED** (integração) | O protótipo da rodada 7 continua válido (piso ≈ 3500× menor). A integração exige um armazenamento novo da incógnita em todas as avaliações de estado; um mapa 𝒯(V) que reconstrói U em double reintroduz o quantum (§5) |
| P0.4 inicialização em equilíbrio discreto | **PASS** | Newton direto em L(U) = 0 (segundos até 801 nós; o Euler implícito não converge em malhas finas, §4). Estados N51–N201 = Euler implícito a ≤ 1e-12. Perturbação física equivalente em coordenadas modais: modo 1 0,1342 / 0,1330 / 0,1325 (≤ 1,3 %), fase −47,1 / −46,8 / −46,6° |
| P1.1 MUSCL implícito | **BLOCKED pelo gate** | P0.2 e P0.3 não aprovados. P0.1 deixou de bloquear: o problema linearizado é bem posto |
| P1.2 convergência espaço–tempo (Roe) | **PASS para o 1º SEAL**; demais eventos NOT_VERIFIED | Detecção refinada: 1ª ordem assintótica em Δt (p ≈ 1,2) e em h (p ≈ 1,07); t*_SEAL ≈ 27,4 ± 0,3 s. PEN/BLOW/2º SEAL só em uma discretização |
| P1.3 contracorrente inclinada | **BLOCKED** | Sem texto primário acessível com dados D ≈ 50 mm (§7) |
| P2 ciclos e Baliño 2010 | **NOT_VERIFIED** | Sem ciclo-limite |
| Visualização PyVista | **PASS** | Chart2D + Matplotlib; 3-D do domínio 1-D com tubo por célula; PNG, GIF e MP4; eventos CSV/JSON (§8) |
| Regressões | **PASS** | Fortran 31/31, Python 123, CLI 8/8; default byte-idêntico ao `cf746ef` |

---

## 1. Ferramentas novas (diagnóstico, opt-in)

| Variável de ambiente | Função |
|---|---|
| `PRIMS_STEADY_NEWTON_OUT=<u>` | Newton em L(U) = 0 (Δt = ∞), Jacobiano por blocos montado, dissipação re-preparada a cada iterado, backtracking na norma escalada; para em ≤ 1e-13 ou no piso de arredondamento (20 meias-passadas sem descida). Escreve `initial_u_file` e um log |
| `PRIMS_LINEARIZATION_OUT=<bin>` + `PRIMS_LINEARIZATION_KIND=ANALYTIC` | J_L = dL/dU analítico (o mesmo da montagem do Newton) e, por célula, v = (α, ρ_l, ρ_g, p, u_l, u_g), A = ∂F/∂U e dS = ∂S/∂U |
| `PRIMS_FACE_SCAN_OUT=<csv>` (+ `PRIMS_FACE_SEGMENT_U`) | Todas as faces de um estado (como em `prepare_dissipation`) e a face da junção ao longo de U_A + θ(U_B − U_A) |
| `PRIMS_NEWTON_PROBE_OUT` (+ `_OLD`, `_DT`) | Newton de um passo rejeitado a partir do estado salvo: norma, face da junção por iterado e ao longo de x + λ dx |
| `PRIMS_GSCAN_IN/OUT` | g(z) = F_g(U_L*) − F_g(U_R*(z)) em z = k/200 e, por z, o estágio e código da primeira avaliação elementar que falha |

Scripts em [validation/diagnostics/ss1_mesh_20261123/](../validation/diagnostics/ss1_mesh_20261123/):
- `steady_case.sh`, `spectral_audit.py`, `modal_projection.py`;
- `face_failure_case.sh`, `rejected_to_u.py`, `newton_probe_case.sh`, `gscan_case.py`;
- `plot_temporal_pyvista.py`.

## 2. P0.1 — Auditoria espectral

### 2.1 Método

- Estado base: o equilíbrio discreto de cada malha, obtido com o Newton estacionário a partir da EDO
  amostrada sem perturbação.
- M = I (médias de célula); J_L v = λ v; taxas em s⁻¹ (λ/ω_t).
- J_L analítico validado contra o J_LAG por diferenças da rodada 7: ‖ΔJ‖/‖J‖ = 7,3e-9 / 5,4e-9 / 3,9e-9
  (N51/N101/N201), com o autovalor dominante idêntico em 5 algarismos.
- Ferramenta: `spectral_audit.py` (`RES/r8/p01/`).

### 2.2 Resultados

| Malha | células | estacionariedade max\|L\|/escala | σ_max (s⁻¹) | nº instáveis | max\|Im λ\| (rad/s) | σ_max sem fontes | hiperbólico | gap mín. das velocidades | σ_∞ (s⁻¹) | máx. do símbolo congelado |
|---|---|---|---|---|---|---|---|---|---|---|
| 51 | 102 | 2,9e-11 | +0,068812 | 2 | 221 | −0,0209 | sim | 86,2 | +0,001946 | +0,001946 |
| 101 | 202 | 8,7e-11 | +0,069190 | 4 | 437 | −0,0236 | sim | 86,0 | +0,001961 | +0,001961 |
| 201 | 402 | 2,3e-10 | +0,069381 | 4 | 870 | −0,0245 | sim | 85,8 | +0,001969 | +0,001969 |
| 401 | 802 | 4,1e-10 | +0,069477 | 6 | 1750 | −0,0245 | sim | 85,8 | +0,001973 | +0,001973 |
| 801 | 1602 | 7,0e-10 | +0,069525 | 6 | 3650 | −0,0243 | sim | 85,8 | +0,001975 | +0,001975 |

Definições:
- **σ_∞:** para cada célula, com A = R Λ R⁻¹ estritamente hiperbólico, σ_∞ = max_i Re(R⁻¹ dS R)_ii. É o
  limite k → ∞ da taxa do símbolo de coeficientes congelados P(k) = −ik A + dS.
- **Máximo do símbolo:** varredura de k até o Nyquist da célula. Coincide com σ_∞: a taxa máxima é
  atingida na alta frequência e é **limitada**.
- Esse máximo está no riser; no duto, σ_∞ ≤ 0.

### 2.3 Famílias modais (rastreadas por forma, MAC ≥ 0,987)

| Família | T (s) | Re λ: N51 → N101 → N201 → N401 → N801 | limite (p ≈ 1) |
|---|---|---|---|
| 1 | 49,8 | +0,0688 → +0,0692 → +0,0694 → +0,0695 → +0,0695 | +0,0696 |
| 2 | 11,2 | −0,0027 → +0,0166 → +0,0263 → +0,0312 → +0,0337 | ≈ +0,036 |
| 3 | 6,6 | −0,0800 → −0,0281 → −0,0009 → +0,0130 → +0,0200 | ≈ +0,027 |
| 4 | 4,7 | −0,234 → −0,128 → −0,071 → −0,042 → −0,027 | ≈ −0,012 |
| 5 | 3,6 | −0,26 → −0,16 → −0,108 → −0,082 | ≈ −0,055 |

O máximo de Re λ por banda de frequência (≥ 100 rad/s) é −26 / −13,7 / −7,1 / −3,8 / −2,0 s⁻¹: o
amortecimento numérico de 1ª ordem cai com h e converge para σ_∞ ≈ +0,002 s⁻¹. Figuras:
`evidence/r8/p01/spectrum_by_mesh.png` e `mode_shapes.png`.

### 2.4 Leitura

- **σ_max(h) é limitado e converge** (diferenças 3,8e-4, 1,9e-4, 9,6e-5, 4,8e-5: ordem 1).
- **Não há perda de hiperbolicidade** em nenhuma célula.
- O crescimento de alta frequência do problema linearizado é limitado por σ_∞ ≈ 0,002 s⁻¹ (fator
  ≈ 1,2 em 100 s): **problema linearizado bem posto**, sem crescimento ∝ k.
- **A instabilidade vem das fontes.** Sem dS, o operador de fluxo é estável (σ_max ≈ −0,024). O
  mecanismo é o acoplamento gravidade/atrito × deriva no riser, de natureza física (ondas de densidade).
  - Ressalva: isso descreve o modelo discreto e seu limite. Não é prova sobre o contínuo, e não houve
    comparação com experimento.
- **Modos curtos:** o número de famílias instáveis converge para **3** (N401 e N801: 6 autovalores). Os
  modos 2 e 3 são **amortecidos artificialmente** em malhas grossas.
  - Uma malha ou um esquema menos difusivo (MUSCL) ativa esses modos.
  - Isso é física do modelo, não instabilidade numérica.
  - Afeta formas de onda e amplitudes de ciclo, não o primeiro selo (§6).
- **Sensibilidade a fontes:** quantificada acima.
- **Sensibilidade a fechamento e contornos:** NOT_VERIFIED. O selo exige Chexal 5, e as linhas de
  contorno não foram separadas.

**Gate P0.1: PASS.** O espectro converge e o mecanismo da instabilidade está identificado; não há
problema de boa colocação.

## 3. P0.2 — Falhas da transmissão e da dissipação

### 3.1 Reprodução em estados congelados

Para cada falha, `last_rejected_state.dat` → (U_old, U_trial) → sonda de Newton com o Δt rejeitado →
varredura g(z) nos iterados e nos pontos de busca em torno do salto (`RES/r8/p02/<caso>/`).

| Caso | Reprodução | Configuração | Dados |
|---|---|---|---|
| (1) P250_N51, 53,98 s | **sim**: os iterados alternam F₃* entre 1057,69799 e 1057,71763 (adim.; ΔF₃* = 0,01965 × ω_ρω_u² ≈ 5,5 Pa, medido diretamente na face; a estimativa ≈ 11 Pa da rodada 7 atribuía ao fluxo toda a alternância de R, que também inclui a variação do próprio iterado) | H4 nos dois | g(z) com raiz única z ≈ 0,482; z_c = 0,4808; g(0) = +0,012 > 0; **g(z_c) = +5,34e-4 / +4,87e-4** nos dois iterados (distância 1,6e-9 relativa) |
| (2) P250_N201, 32,12 s | **sim**: a partir de H7 (g₀ = −0,0121), a direção de Newton leva a estados em que a face tenta H4 e falha (1625/1627); o passo pleno dá 3625 | H7 → "H4" | α_R ≈ 3,2e-12; **em z = 0 a solução interna falha** em parte dos estados vizinhos |
| (3) P250_N101_dt0.25, 35,30 s | **sim**: H7 (g₀ = −1,84e-3); ‖R‖ oscila 1,1–1,9e-10 em torno de `tol_res`; F₃* salta por um quantum de 1,8e-9 adim.; na busca linear aparecem 1625/1627 | H7 com tentativas H4 | α_R ≈ 3,2e-10; mesma falha intermitente em z = 0 |

Falha elementar registrada (estágio e código de `t1s_res`):
- em z = 0, **estágio 3 (curva cinemática RK4) com código 53** (= 40 + CLOSURE_DERIVATIVE 13) e
  U₂ ≈ 8e-15 a 8e-13 no estado que entra na curva;
- em z > 0,7, código 71 (CHEXAL_DOMAIN: a curva sai do domínio); isso é esperado e inofensivo.

A falha (3) também leva ao término `PREPARE_DISSIPATION` (9323 = 8000 + 1323). O piso de H7 faz a norma
oscilar em torno de `tol_res`, e a seleção frágil produz as recusas.

### 3.2 Mecanismo

1. **Seleção H4/H7 por pontos que mudam com o estado.**
   - `t1s_face` primeiro avalia g em z_c = √α da célula do riser. Se g(z_c) ≥ 0, procura a raiz H4 acima
     de z_c e não consulta g₀.
   - Senão, resolve em z = 0 (estágio G0) e decide pelo sinal de g₀. Se essa solução falha, reduz z por 4.
   - Com α_R ≈ 1e-12, z_c ≈ 1e-6. A curva cinemática de z_c até 0 avalia o Chexal em α ≈ 1e-15, onde o
     **teste de consistência da derivada** (CLOSURE_DERIVATIVE) falha de modo dependente do
     arredondamento.
   - Resultado: estados a 1e-9 alternam entre H7 (status 0) e "H4" (1625/1627). A falha **não é física**;
     é a fronteira α → 0 do fechamento sendo avaliada numericamente.
2. **Limites H4 ↔ H7.** O código impõe o limite comum em |g₀| ≤ tolerância da face (H4(z = 0) = H7(s = 0),
   rodada 6, §4: contínuo e Lipschitz).
   - Nos casos (2) e (3), g₀ = −0,012 e −0,0018 estão longe da troca. A alternância vem da **falha de
     avaliação**, não de uma descontinuidade lim_{g₀→0⁻} F_H7 ≠ lim_{g₀→0⁺} F_H4.
   - Não foi encontrada evidência de salto entre as duas configurações.
3. **Caso (1).** A raiz H4 é única, mas o subproblema interno (p_L*, p_M | z) devolve g(z_c) 9 % diferente
   para estados a 1e-9, com resíduo interno convergido. Isso indica condicionamento muito ruim do sistema
   interno 2×2 nesse estado: o resíduo aceito pelo critério de estagnação não determina bem a solução.
   O número de condição não foi medido: **NOT_VERIFIED**.

### 3.3 Por que não corrigido

- A correção comprovável de (2)/(3) é avaliar o extremo α → 0 da curva cinemática com o **limite
  analítico do Chexal** (C₀ → 0, V_gj → 0,34419 m/s, F_g de classe C¹, rodada 5), em vez do teste de
  consistência por diferenças em α ≲ 1e-12.
  - Isso altera a avaliação constitutiva perto da fronteira do domínio (é um novo ramo do fechamento) e
    precisa de derivação e qualificação próprias.
  - Relaxar o teste seria uma tolerância permissiva; pular os estágios seria uma aproximação O(α).
  - Ambas as saídas são vedadas pelo mandato.
- A correção de (1) exige medir o condicionamento interno; não foi feita.
- **Gate P0.2: BLOCKED**, com reprodução determinística (fixtures, scripts e varreduras em
  `evidence/r8/p02/`).

## 4. P0.4 — Inicialização em equilíbrio discreto

- **Por que o Euler implícito com Δt grande falhava em N401 (rodada 7):**
  - O amortecimento do Euler implícito num modo λ é 1/|1 − λΔt|. Ele só fica < 1 para
    Δt > 2 Re λ/|λ|² ≈ 6,7 s (modo 1).
  - O piso H7 ∝ Δt/Δs impede Δt dessa ordem nas malhas finas, então a iteração amplifica o modo instável
    em vez de convergir.
  - O Newton direto em L(U) = 0 não tem essa limitação.
- **Newton estacionário** (`steady_case.sh`, `RES/steady/`):

  | Malha | iterações | max\|L\|/escala final | tempo (s) | ṁ_g entrada / saída (adim.) |
  |---|---|---|---|---|
  | 51 | 10 | 2,9e-11 | 5,8 | 2,506325817868205e-4 / igual |
  | 101 | 9 | 8,7e-11 | 6,7 | igual a 1e-16 |
  | 201 | 14 | 2,3e-10 | 17 | igual a 1e-16 |
  | 401 | 8 | 4,1e-10 | 19 | igual a 1e-16 |
  | 801 | 8 | 7,0e-10 | 40 | igual |

  - O piso cresce como 1/Δs (L é uma diferença de fluxos dividida por Δs).
  - Concordância com os estacionários por Euler implícito da rodada 7: 2,7e-14 / 2,8e-14 / 9,6e-13.
- **Perturbação:** a mesma p(s,0) = p_ss,h + ΔP·½[1 − tanh((s − L_p)/w)], w = 2 m, em coordenada física.
  - Projeção conservativa exata: integral de δp ≤ 3,5e-15.
  - Norma ‖δU‖ (independente da malha, com pesos Δs) = 6,398e-3 / 6,400e-3 / 6,400e-3 (250 Pa).
- **Projeção nos modos instáveis** (`modal_projection.py`; autovetor direito normalizado na norma com
  pesos Δs, fase pelo maior componente; esquerdo de `scipy.linalg.eig`):

  | Malha | ΔP | \|a₁\| (T 49,8 s) | fase₁ | \|a₂\| (T 11,2 s) | fase₂ |
  |---|---|---|---|---|---|
  | 51 | 250 | 0,13420 | −47,06° | 0,08606 | −71,66° |
  | 101 | 250 | 0,13303 | −46,76° | 0,08366 | −70,64° |
  | 201 | 250 | 0,13246 | −46,60° | 0,08258 | −70,10° |
  | 51 | 50 | 0,02684 | −47,06° | 0,01721 | −71,66° |
  | 101 | 50 | 0,02661 | −46,76° | 0,01673 | −70,64° |

  - Com 50 Pa, a amplitude é exatamente 1/5 da de 250 Pa.
  - A projeção no modo 3 de N51 pegou uma família vizinha (Im 0,962; a família rastreada é 0,939):
    excluída da comparação.
- **Gate P0.4: PASS.** Estados-base rastreáveis e perturbações equivalentes em coordenadas modais
  (modo 1 ≤ 1,3 %, modo 2 ≤ 4 %).

## 5. P0.3 — Reformulação H7: por que a integração ficou bloqueada

- Com R_U(𝒯(V)) e U = 𝒯(V) calculado em double antes de chamar `point_state`, a pressão volta a ser
  recuperada de U₁ arredondado: o quantum nCl²·ε reaparece no resíduo. O ganho do protótipo vinha de
  avaliar o fluxo **diretamente** a partir de p (ou de δρ).
- Integrar exige que **todas** as avaliações de estado aceitem a incógnita reformulada e calculem p sem
  passar por U₁:
  - célula (`point_state`, `compute_primitive_variables`);
  - face Roe e matriz de dissipação;
  - face T1/selo (curvas acústicas e cinemática, já em (p, U₃) no modo bem condicionado);
  - contornos e Jacobianos.
- É uma mudança de arquitetura no solver, não um transformador local. Também não pode ser qualificada em
  H7 enquanto a P0.2 continuar bloqueada: as falhas em α → 0 dominam antes do piso.
- **Gate P0.3: BLOCKED** (integração). O protótipo da rodada 7 (`h7_floor_prototype.py`) continua sendo a
  evidência.
- Desenho registrado: estado armazenado (δU₁ = U₁ − U₁ⁿ no passo, ou p nas células com α < α*), com p
  calculado sem cancelamento e J_V = J_U ∂𝒯/∂V nos blocos.

## 6. P1.2 — Convergência espaço–tempo do primeiro selo (Roe)

- Detecção de eventos com resolução controlada a partir de `junction_transmission.csv` (por passo
  aceito):
  - SEAL = primeiro passo em H7 depois de H4;
  - estimativa refinada = zero da extrapolação linear de G_g* pelos dois últimos passos H4, limitada a
    [t_H4, t_H7].
- Semente 250 Pa, com o mesmo binário `cf746ef` das campanhas.

| | Δt_max 0,25 | 0,125 | 0,0625 | razão | ordem | Richardson |
|---|---|---|---|---|---|---|
| N51 | 29,493 | 28,705 | 28,354 | 2,25 | 1,17 | 28,07 |
| N101 | 29,050 | 28,337 | 28,035 | 2,36 | 1,24 | 27,81 |
| malha (Δt 0,125): N51 / N101 / N201 | 28,705 / 28,337 / 28,162 | | | 2,10 | **1,07** | 28,00 |

- No passo (sem refinamento), os valores eram 28,81 / 28,43 / 28,18 s e a ordem aparente era ≈ 0,6,
  efeito da quantização em Δt. Com o refinamento, as duas direções estão no regime assintótico de 1ª
  ordem.
- Modelo aditivo t ≈ t* + a h + b Δt (b ≈ 4,8 s/s, a·h_N201 ≈ 0,18 s): **t*_SEAL ≈ 27,4 ± 0,3 s**.
- PEN (35,56 / 36,17 s em N51/N101), BLOW (58,05 s) e o 2º SEAL (64,65 s) só existem em uma ou duas
  discretizações, porque as falhas da §3 encerram as execuções: **NOT_VERIFIED**.
- O intervalo SEAL→SEAL (36,24 s, N101) é transiente de partida.
- MUSCL (comparação Roe × MUSCL): **BLOCKED** (§7.1).

## 7. Itens bloqueados por gate ou fonte

### 7.1 P1.1 MUSCL implícito — BLOCKED pelo gate

- Pela governança da rodada, o MUSCL só entra depois dos testes P0.
- A P0.1 **não** bloqueia mais: o problema linearizado é bem posto e σ_∞ é pequeno.
- A P0.2 (falhas da face em α → 0) e a P0.3 continuam bloqueadas, e o MUSCL **reduziria** o amortecimento
  que hoje esconde os modos 2–3.
- Requisitos de implementação (rodada 7, §6) mantidos:
  - estêncil de 5 pontos;
  - limitadores no Newton;
  - reconstrução hidrostática;
  - traços de 1ª ordem nas células 53|54;
  - positividade em α ≈ 1e-14.

### 7.2 P1.3 Contracorrente inclinada — BLOCKED

- Ghiaasiaan et al. (1995, NSE 119(3), OSTI 46152): D = 19 mm, 0–60° da vertical, j_l ≤ 0,1 m/s, só
  médias de trecho. Insuficiente para D = 52,5 mm.
- Bhagwat & Ghajar (2014, IJMF 59:186–205, DOI 10.1016/j.ijmultiphaseflow.2013.11.001): texto primário
  inacessível nesta sessão.
  - Só metadados ([HERO/EPA](https://hero.epa.gov/hero/index.cfm/reference/details/reference_id/8638519),
    [ResearchGate](https://www.researchgate.net/publication/259513558)).
  - Uma revisão descreve aplicabilidade de −90° a 90°, mas sem os dados de contracorrente.
- No PRIMS-F, o fechamento 3 (Bhagwat) termina em u_l = 0⁺ (rodada 20/11).
- Nenhum fechamento novo foi derivado; a restrição Chexal foi mantida.

### 7.3 P2 — NOT_VERIFIED

Sem ciclo-limite. A definição está registrada: Δp_exp = 0,51 bar na **base do riser** (`p_riser_base`),
T_exp = 85,6 s.

## 8. Visualização temporal (PyVista)

Módulo [plot_temporal_pyvista.py](../validation/diagnostics/ss1_mesh_20261123/plot_temporal_pyvista.py),
PyVista 0.48.4 / VTK 9.6.2, renderização off-screen no WSL. MP4 via `imageio-ffmpeg` 0.8.1, instalado
isolado em `RES/pylib` (`PYTHONPATH`).

- **A. Séries temporais** (`pyvista.Chart2D`, uma escala por painel, e réplica Matplotlib para impressão):
  - p_in e p na base do riser (kPa);
  - G_g* e G_l* na face da junção (kg m⁻² s⁻¹);
  - α_g na saída;
  - M_g e M_l (kg);
  - configuração H4/H7.
  Eventos SEAL/PEN/BLOW tracejados; legenda com o intervalo disponível e o término de cada execução.
  Comparações: malhas (N51/N101/N201, semente 250 Pa) e Δt (N51/N101 × 0,25/0,125/0,0625).
- **B. 3-D:** a linha central é reconstruída da geometria real do deck:
  - duto a −2° com L_p = 57,4 m;
  - catenária x = C_A asinh(s/C_A), z = C_A(cosh(x/C_A) − 1), com C_A = 3,018 m;
  - um tubo com **um segmento por célula**, colorido pelo valor da célula (constante por partes, sem
    interpolação espacial nem campo 3-D inventado);
  - raio exagerado e escala vertical ×2, ambos declarados na tela;
  - marcadores de junção, base e topo do riser e entrada;
  - junção vermelha em H7 (selo);
  - frente líquida no duto (definição de exibição: célula mais a montante do trecho contínuo com
    holdup ≥ 0,95 junto à junção);
  - texto com t, configuração, p_base e último evento.
  - Só snapshots calculados (`fields.csv`), sem extrapolar além do último passo aceito.
  - `--interactive` abre uma janela com controle deslizante de tempo.
- **Execuções dedicadas** (mesma IC e binário das campanhas, com campos a cada 0,25–0,5 s):
  - `VIZ_P250_N51` (0–45 s, COMPLETED);
  - `VIZ_P250_N101` (0–65,01 s, 123 snapshots). Termina na mesma recusa 1071 (célula 184) de P250_N101:
    reprodução determinística com os campos densos.
  - SEAL → PEN → BLOW → 2º SEAL visíveis na animação.
- **C. Exportações** (`RES/r8/viz/`; cópias leves em `evidence/r8/viz/`):
  - `timeseries_pyvista.png`, `timeseries_matplotlib.png`;
  - `ss1_3d_<malha>_<alpha|p>_t*.png`, `.gif`, `.mp4`;
  - `events.csv`, `events.json`.

## 9. Regressões

| Verificação | Resultado |
|---|---|
| Builds release / `check_all` | OK (`d9d8db61…` / `467f1b75…`) |
| `make test` | **31/31** (inclui `test_junction_t1`, `test_junction_seal`: T1, LIQUID_BRIDGE, RH da frente, Jacobianos H4/H7; `test_chexal_*`; `test_steady`) |
| Python | **123 OK** |
| CLI | **8/8** (T2/Bhagwat/Chexal default, contrato de fechamento, telemetria, inventário) |
| Default × `cf746ef` (SS1 N51, Δt 0,125, 0–20 s) | **byte-idêntico**: `monitor`, `conservation`, `fields`, `boundary_conditions`, `junction_transmission`, `momentum_ledger`, `checkpoint`, `rejected_proposals`, `steps` 1–12, contrato (exceto `input_file`) |
| Conservação | balanços dos monitores (`balance_*`) nas execuções novas; Newton estacionário com ṁ entrada = saída a 1e-16 |

## 10. Matriz de status

| Item | Status |
|---|---|
| P0.1 σ_max(h) limitado e convergente; hiperbolicidade; σ_∞ | **PASS** |
| P0.1 sensibilidade a fontes | **PASS** (instabilidade dirigida pelas fontes) |
| P0.1 sensibilidade a fechamento e contornos | **NOT_VERIFIED** |
| P0.2 reprodução das três falhas | **PASS** |
| P0.2 causa de (2)/(3): CLOSURE_DERIVATIVE em α → 0 na curva cinemática | **PASS (identificada)** |
| P0.2 causa de (1): condicionamento interno | **NOT_VERIFIED** |
| P0.2 correção | **BLOCKED** |
| P0.3 integração δρ/δp | **BLOCKED** |
| P0.4 equilíbrio discreto (Newton) e perturbação equivalente | **PASS** |
| P1.1 MUSCL | **BLOCKED** (gate) |
| P1.2 1º SEAL em h e Δt (Roe) | **PASS** (ordem ≈ 1, t* ≈ 27,4 ± 0,3 s) |
| P1.2 PEN/BLOW/T/Δp | **NOT_VERIFIED** |
| P1.3 | **BLOCKED** |
| P2 | **NOT_VERIFIED** |
| Visualização PyVista | **PASS** |
| Regressões | **PASS** |

## 11. Commits, binários e comandos

Commits locais (sem push): `3b0bfab` (diagnósticos opt-in e ferramentas), `671b187` (relatório,
handoff, evidência), HEAD (este registro de hashes).

Binários em `RES/bin/` (não versionados):
- `prims_f_cf746ef` (campanhas, `91d52b44…`);
- `prims_f_r8_final` (diagnósticos round 8, `d9d8db61…`).

```bash
D=validation/diagnostics/ss1_mesh_20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
bash $D/steady_case.sh 401                     # Newton estacionário + linearização analítica
python3 $D/spectral_audit.py $RES/r8/p01 $RES/steady/LINA_N{51,101,201,401,801}.bin --fd $RES/lin/LIN_N{51,101,201}.bin
python3 $D/modal_projection.py out.json 101:$RES/steady/LINA_N101.bin:$RES/ic/U_N101_dp0.txt:$RES/ic/U_N101_dp250.txt:dp250
bash $D/face_failure_case.sh P250_N201 201; bash $D/newton_probe_case.sh P250_N201 201
python3 $D/gscan_case.py pick $RES/r8/p02/P250_N201/newton_probe.csv pairs.txt
PRIMS_GSCAN_IN=pairs.txt PRIMS_GSCAN_OUT=gscan.csv bin/prims_f $RES/r8/p02/P250_N201/probe.nml
PYTHONPATH=$RES/pylib python3 $D/plot_temporal_pyvista.py OUT --series N51=RUN ... --anim N51=RUN --var alpha
```
